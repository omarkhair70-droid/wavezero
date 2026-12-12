package com.omarkhair.wavezero

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.BitmapFactory
import android.media.*
import android.net.Uri
import android.os.Handler
import android.os.Looper
import androidx.core.content.FileProvider
import com.omarkhair.wavezero.studio.ProjectStore
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.*
import java.util.concurrent.Executors

/** Private preview only. Picker requests and mic ownership belong to the foreground Activity. */
class StudioBridge(private val host: Activity, private val pausePlayer: () -> Unit) :
    MethodChannel.MethodCallHandler {
    private val ui = Handler(Looper.getMainLooper())
    private val io = Executors.newSingleThreadExecutor()
    private val audio = host.getSystemService(AudioManager::class.java)!!
    private val store by lazy {
        ProjectStore(File(host.filesDir, "studio-v1")) { bytes ->
            val opts = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeByteArray(bytes, 0, bytes.size, opts)
            if (opts.outMimeType != "image/png" || opts.outWidth !in 1..2048 || opts.outHeight !in 1..2048) false
            else BitmapFactory.decodeByteArray(bytes, 0, bytes.size)?.let { it.recycle(); true } ?: false
        }
    }
    private class Request(val call: MethodCall, val answer: MethodChannel.Result) {
        val id get() = call.argument<String>("id").orEmpty()
        val review get() = call.argument<Boolean>("review") == true
    }
    private var pending: Request? = null
    private var input: File? = null
    @Volatile private var disposed = false
    @Volatile private var foreground = false
    @Volatile private var active: Overdub? = null
    @Volatile private var fault = ""
    private val focus = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_EXCLUSIVE)
        .setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA)
            .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build())
        .setOnAudioFocusChangeListener({ if (it < 0) interrupt("Audio focus changed") }, ui).build()
    private val devices = object : AudioDeviceCallback() {
        override fun onAudioDevicesRemoved(removedDevices: Array<out AudioDeviceInfo>) {
            if (removedDevices.isNotEmpty()) interrupt("Audio route disconnected")
        }
    }
    private fun interrupt(message: String) { active?.abort(message) }
    fun resume() { foreground = true }
    fun pause() { foreground = false; interrupt("Recording stopped in background") }
    fun dispose() {
        disposed = true
        pause()
        pending = null
        io.execute { input?.delete() }
        io.shutdown()
    }
    private fun fail(r: Request, e: Exception) {
        val code = when {
            e is SecurityException -> "PERMISSION"
            e.message?.contains("conflict", true) == true -> "CONFLICT"
            else -> "STUDIO"
        }
        if (!disposed) r.answer.error(code, e.message ?: "Operation failed", null)
    }
    private fun work(r: Request, fn: () -> Any?) {
        io.execute {
            try {
                val value = fn()
                ui.post { if (!disposed) r.answer.success(value) }
            } catch (e: Exception) { ui.post { fail(r, e) } }
        }
    }
    private fun selected(uri: Uri): File {
        require(uri.scheme == "content") { "Select a local document" }
        val f = File.createTempFile("wz-pick-", ".part", host.cacheDir)
        try {
            require(f.usableSpace > 40L * 1024 * 1024) { "Free storage before importing" }
            host.contentResolver.openInputStream(uri)!!.use { src ->
                f.outputStream().use { dest ->
                    val buf = ByteArray(32768)
                    var total = 0
                    while (true) {
                        val n = src.read(buf)
                        if (n < 0) break
                        total += n
                        require(!disposed && n > 0 && total <= 33554432) { "Cancelled or over 32 MiB" }
                        dest.write(buf, 0, n)
                    }
                }
            }
            return f
        } catch (e: Exception) { f.delete(); throw e }
    }
    private fun clear() { store.discard(); input?.delete(); input = null }
    fun result(request: Int, code: Int, data: Intent?): Boolean {
        if (request != 8191) return false
        val r = pending ?: return true
        pending = null
        val uri = data?.data
        if (code != Activity.RESULT_OK || uri == null) {
            if (r.call.method == "export") r.answer.error("CANCELLED", "Picker cancelled", null)
            else r.answer.success(null)
            return true
        }
        work(r) {
            when (r.call.method) {
                "inspect" -> {
                    clear()
                    input = selected(uri)
                    try { store.inspect(input!!) } catch (e: Exception) { clear(); throw e }
                }
                "importTake" -> {
                    val take = selected(uri)
                    try { store.addTake(r.id, take, 0L) } finally { take.delete() }
                }
                else -> {
                    val file = store.output(r.id, r.review)
                    require(uri.scheme == "content")
                    host.contentResolver.openOutputStream(uri, "wt")!!.use { dest ->
                        file.inputStream().use { require(it.copyTo(dest) == file.length()) }
                    }
                    null
                }
            }
        }
        return true
    }
    fun permission(code: Int): Boolean {
        if (code != 8192) return false
        val r = pending ?: return true
        pending = null
        if (!allowed()) fail(r, SecurityException("Microphone denied"))
        else if (foreground) start(r)
        else r.answer.error("INTERRUPTED", "Return to the desk and tap Record again", null)
        return true
    }
    private fun allowed() = host.checkSelfPermission(Manifest.permission.RECORD_AUDIO) ==
        PackageManager.PERMISSION_GRANTED

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val r = Request(call, result)
        val op = call.method
        val session = active
        if (op == "status") {
            result.success(mapOf("recording" to (session != null), "error" to fault,
                "elapsed" to (session?.elapsedMs ?: 0)))
            return
        }
        if (op == "stop" || op == "cancelRecord") {
            if (session != null && session.id != r.id) { result.error("BUSY","Another project",null); return }
            session?.finish(op == "stop")
            work(r) {
                if (op == "cancelRecord") null
                else {
                    check(fault.isEmpty()) { fault }
                    store.open(r.id)
                }
            }
            return
        }
        if (pending != null || session != null) { result.error("BUSY","Finish current action",null); return }
        try {
            when (op) {
                "inspect", "importTake", "export" -> {
                    val intent = if (op == "export") Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                        type = if (r.review) "application/zip" else "audio/wav"
                        putExtra(Intent.EXTRA_TITLE, if (r.review) "WaveZero-review.zip" else "WaveZero-mix.wav")
                    } else Intent(Intent.ACTION_OPEN_DOCUMENT).setType("*/*")
                    pending = r
                    host.startActivityForResult(intent.addCategory(Intent.CATEGORY_OPENABLE)
                        .putExtra(Intent.EXTRA_LOCAL_ONLY, true), 8191)
                }
                "share" -> io.execute {
                    try {
                        val file = store.output(r.id, r.review)
                        val uri = FileProvider.getUriForFile(host, host.packageName + ".studio", file)
                        val share = Intent(Intent.ACTION_SEND).apply {
                            type = if (r.review) "application/zip" else "audio/wav"
                            putExtra(Intent.EXTRA_STREAM, uri)
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        }
                        ui.post {
                            if (!disposed) try {
                                check(foreground)
                                host.startActivity(Intent.createChooser(share, null))
                                result.success(null)
                            } catch (e: Exception) { fail(r, e) }
                        }
                    } catch (e: Exception) { ui.post { fail(r, e) } }
                }
                "record" -> if (allowed()) start(r) else {
                    pending = r
                    host.requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), 8192)
                }
                else -> work(r) {
                    when (op) {
                        "list" -> mapOf("projects" to store.list())
                        "library" -> store.library(call.argument<String>("audition"))
                        "discard" -> { clear(); null }
                        "commit" -> store.commit().also { clear() }
                        "open" -> store.open(r.id)
                        else -> store.command(op, r.id, call.arguments as Map<*, *>)
                    }
                }
            }
        } catch (e: Exception) { pending = null; fail(r, e) }
    }
    private fun start(r: Request) {
        try {
            check(foreground && active == null)
            pausePlayer()
            val rec = Overdub(r.id, host.cacheDir)
            check(audio.requestAudioFocus(focus) == AudioManager.AUDIOFOCUS_REQUEST_GRANTED) { "Audio focus refused" }
            active = rec
            fault = ""
            audio.registerAudioDeviceCallback(devices, ui)
            io.execute {
                var started = false
                try {
                    rec.run(store, { foreground && allowed() }) {
                        started = true
                        ui.post { if (!disposed) r.answer.success(null) }
                    }
                } catch (e: Exception) {
                    fault = e.message ?: "Recording interrupted"
                    if (!started) ui.post { fail(r, e) }
                } finally {
                    active = null
                    ui.post {
                        if (active == null) {
                            audio.unregisterAudioDeviceCallback(devices)
                            audio.abandonAudioFocusRequest(focus)
                        }
                    }
                }
            }
        } catch (e: Exception) {
            active = null
            audio.abandonAudioFocusRequest(focus)
            fail(r, e)
        }
    }
}

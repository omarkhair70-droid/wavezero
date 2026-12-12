package com.omarkhair.wavezero

import android.annotation.SuppressLint
import android.media.*
import android.os.SystemClock
import com.omarkhair.wavezero.studio.ProjectStore
import java.io.*
import java.nio.ByteBuffer
import java.nio.ByteOrder

/** One foreground capture. Never auto-resumes. Times are command offsets, not calibrated latency. */
class Overdub(val id: String, private val cache: File) {
    @Volatile private var stop = false
    @Volatile private var keep = true
    @Volatile private var failure = ""
    @Volatile var elapsedMs = 0
        private set
    fun abort(reason: String) { failure = reason; finish(false) }
    fun finish(save: Boolean) { if (!save) keep = false; stop = true }

    @SuppressLint("MissingPermission")
    fun run(store: ProjectStore, available: () -> Boolean, started: () -> Unit) {
        val backing = File.createTempFile("wz-guide-", ".wav", cache).also { check(it.delete()) }
        val take = File.createTempFile("wz-voice-", ".wav", cache)
        var input: AudioRecord? = null
        var monitor: MediaPlayer? = null
        try {
            check(cache.usableSpace > 50000000L) { "Free storage to record" }
            store.monitor(id, backing)
            check(available() && !stop) { "Recording cancelled" }
            if (backing.isFile) {
                val player = MediaPlayer()
                monitor = player
                player.setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build())
                player.setDataSource(backing.absolutePath)
                player.setOnErrorListener { _, _, _ -> abort("Backing failed"); true }
                player.prepare()
            }
            val min = AudioRecord.getMinBufferSize(48000, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT)
            check(min > 0) { "48 kHz microphone unavailable" }
            val mic = AudioRecord(MediaRecorder.AudioSource.MIC, 48000, AudioFormat.CHANNEL_IN_MONO,
                AudioFormat.ENCODING_PCM_16BIT, maxOf(8192, min * 2))
            input = mic
            check(mic.state == AudioRecord.STATE_INITIALIZED && available() && !stop)
            var count = 0
            var timingUs = 0L
            RandomAccessFile(take, "rw").use { wav ->
                wav.seek(44)
                mic.startRecording()
                val t0 = SystemClock.elapsedRealtimeNanos()
                check(mic.recordingState == AudioRecord.RECORDSTATE_RECORDING)
                monitor?.start()
                timingUs = if (monitor == null) 0L else -(SystemClock.elapsedRealtimeNanos() - t0) / 1000
                started()
                val block = ByteArray(1920)
                var last = t0
                var inRoute: Int? = null
                var outRoute: Int? = null
                while (!stop && count < 5760000) {
                    check(available()) { "Permission or focus lost" }
                    val route = mic.routedDevice?.id
                    if (inRoute != null && route != inRoute) error("Microphone route changed")
                    inRoute = route
                    if (monitor?.isPlaying == true) {
                        val output = monitor.routedDevice?.id
                        if (outRoute != null && output != outRoute) error("Monitor route changed")
                        outRoute = output
                    }
                    val n = mic.read(block, 0, minOf(block.size, 5760000 - count), AudioRecord.READ_NON_BLOCKING)
                    val now = SystemClock.elapsedRealtimeNanos()
                    check(n >= 0 && now - last < 1500000000L) { "No microphone data" }
                    if (n == 0) { Thread.sleep(4); continue }
                    last = now
                    wav.write(block, 0, n)
                    count += n
                    elapsedMs = count / 96
                }
                mic.stop()
                monitor?.pause()
                check(failure.isEmpty()) { failure }
                if (!keep) return
                check(count >= 9600) { "Take too short" }
                val h = ByteBuffer.allocate(44).order(ByteOrder.LITTLE_ENDIAN)
                h.put("RIFF".toByteArray()).putInt(36 + count).put("WAVEfmt ".toByteArray())
                    .putInt(16).putShort(1).putShort(1).putInt(48000).putInt(96000)
                    .putShort(2).putShort(16).put("data".toByteArray()).putInt(count)
                wav.seek(0)
                wav.write(h.array())
                wav.fd.sync()
            }
            if (keep) store.addTake(id, take, timingUs)
        } finally {
            input?.release()
            monitor?.release()
            backing.delete()
            take.delete()
        }
    }
}

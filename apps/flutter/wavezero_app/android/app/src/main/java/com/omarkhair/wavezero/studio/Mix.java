package com.omarkhair.wavezero.studio;

import java.io.*;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.StandardCopyOption;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.util.zip.ZipEntry;
import java.util.zip.ZipOutputStream;

/**
 * Offline two-lane renderer shared by Android and the JVM bench. Call off the UI
 * thread with private, immutable sources and a new output path. Interrupt the
 * worker to cancel. No playback, permission, network or background service here.
 */
public final class Mix {
    private Mix() {}
    private static final int RATE = 48000;
    private static final int MAX_SECONDS = 120;
    private static final int MAX_OFFSET = 60000;
    private static final int BLOCK = 4096;

    /** Trims remove material. Offset places the retained material on the timeline. */
    public static final class Edit {
        public final int trimStartMs, trimEndMs, offsetMs;
        public final double gain;
        public final boolean mute;

        public Edit(int trimStartMs, int trimEndMs, int offsetMs, double gain, boolean mute) {
            this.trimStartMs = trimStartMs;
            this.trimEndMs = trimEndMs;
            this.offsetMs = offsetMs;
            this.gain = gain;
            this.mute = mute;
        }
    }

    private static void check(boolean valid, String message) throws IOException {
        if (!valid) throw new IOException(message);
    }

    private static void cancelled() throws InterruptedIOException {
        if (Thread.currentThread().isInterrupted()) throw new InterruptedIOException("Cancelled");
    }

    /** A cursor, never an array the size of the entire recording. */
    private static final class Wave implements Closeable {
        final RandomAccessFile file;
        int channels, rate, frames;
        long start;

        Wave(File source, int maxSeconds) throws IOException {
            check(source != null && source.isFile(), "Choose an available local WAV file");
            file = new RandomAccessFile(source, "r");
            try {
                readHeader(maxSeconds);
            } catch (IOException | RuntimeException e) {
                close();
                throw e;
            }
        }

        int u16() throws IOException {
            return Short.reverseBytes(file.readShort()) & 65535;
        }

        long u32() throws IOException {
            return Integer.reverseBytes(file.readInt()) & 0xffffffffL;
        }

        void readHeader(int maxSeconds) throws IOException {
            long length = file.length();
            check(length >= 44 && length <= 40L * 1024 * 1024, "WAV size outside limits");
            check(file.readInt() == 0x52494646 && u32() == length - 8 &&
                    file.readInt() == 0x57415645, "Expected a complete RIFF/WAVE file");
            long bytes = 0;
            for (int chunks = 0; file.getFilePointer() < length; chunks++) {
                check(chunks < 128 && length - file.getFilePointer() >= 8, "Invalid WAV chunks");
                int id = file.readInt();
                long size = u32(), next = file.getFilePointer() + size + (size & 1);
                check(next <= length, "Truncated WAV data");
                if (id == 0x666d7420) { // fmt
                    check(channels == 0 && (size == 16 || size == 18) && u16() == 1,
                            "Use standard PCM16 WAV");
                    channels = u16();
                    rate = (int) u32();
                    check((channels == 1 || channels == 2) && (rate == 44100 || rate == RATE),
                            "Use 44.1 or 48 kHz mono/stereo");
                    check(u32() == rate * channels * 2 && u16() == channels * 2 && u16() == 16 &&
                            (size == 16 || u16() == 0), "Invalid PCM16 format");
                } else if (id == 0x64617461) { // data
                    check(start == 0 && channels != 0, "Missing format or duplicate WAV audio");
                    start = file.getFilePointer();
                    bytes = size;
                }
                file.seek(next);
            }
            check(bytes > 0 && bytes % (2 * channels) == 0, "Empty or unaligned WAV audio");
            frames = (int) (bytes / (2 * channels));
            check(frames <= maxSeconds * rate, "WAV exceeds duration limit");
        }

        @Override public void close() throws IOException { file.close(); }
    }

    public static int duration(File wav) throws IOException {
        try (Wave wave = new Wave(wav, MAX_SECONDS + MAX_OFFSET / 1000)) {
            return (int) Math.round(1000.0 * wave.frames / wave.rate);
        }
    }

    // 44.1 -> 48 has precisely 160 phases. Windowed sinc with unit DC gain.
    private static final int RADIUS = 8;
    private static final double[][] TAPS = taps();

    private static double sinc(double x) {
        return x == 0 ? 1 : Math.sin(Math.PI * x) / (Math.PI * x);
    }

    private static double[][] taps() {
        double[][] table = new double[160][2 * RADIUS];
        for (int phase = 0; phase < table.length; phase++) {
            double sum = 0;
            for (int j = 0; j < table[phase].length; j++) {
                double x = j + 1 - RADIUS - phase / 160.0;
                sum += table[phase][j] = sinc(x) * sinc(x / RADIUS);
            }
            for (int j = 0; j < table[phase].length; j++) table[phase][j] /= sum;
        }
        return table;
    }

    private static final class Lane {
        final Wave wave;
        final int first, limit, offset, end;
        final double gain;
        final byte[] buffer = new byte[(BLOCK + RADIUS * 2 + 2) * 4];

        Lane(Wave wave, Edit edit) throws IOException {
            this.wave = wave;
            check(edit != null && edit.trimStartMs >= 0 && edit.trimEndMs >= 0 &&
                    edit.trimStartMs <= MAX_SECONDS * 1000 && edit.trimEndMs <= MAX_SECONDS * 1000 &&
                    edit.offsetMs >= -MAX_OFFSET && edit.offsetMs <= MAX_OFFSET &&
                    edit.gain >= 0 && edit.gain <= 2, "Invalid trim, offset or level");
            first = (int) Math.round(edit.trimStartMs * (double) wave.rate / 1000);
            limit = wave.frames - (int) Math.round(edit.trimEndMs * (double) wave.rate / 1000);
            offset = edit.offsetMs * (RATE / 1000);
            end = offset + (int) Math.round((limit - first) * (double) RATE / wave.rate);
            check(first < limit && end > 0, "Edits remove this entire lane");
            gain = edit.mute ? 0 : 0.65 * edit.gain;
        }

        int sample(int frame, int channel) {
            int p = 2 * (frame * wave.channels + channel);
            return (buffer[p] & 255) | (buffer[p + 1] << 8);
        }

        void add(double[] sum, int pos, int count) throws IOException {
            int from = Math.max(pos, offset), to = Math.min(pos + count, end);
            if (gain == 0 || from >= to) return;
            boolean nativeRate = wave.rate == RATE;
            int step = nativeRate ? 160 : 147;
            int base = Math.max(first, first + (from - offset) * step / 160 - RADIUS);
            int bound = Math.min(limit, first + (to - offset) * step / 160 + RADIUS + 1);
            wave.file.seek(wave.start + (long) base * wave.channels * 2);
            wave.file.readFully(buffer, 0, (bound - base) * wave.channels * 2);
            for (int i = from; i < to; i++) {
                int clock = (i - offset) * step;
                int center = first + clock / 160;
                int out = 2 * (i - pos);
                for (int ch = 0; ch < wave.channels; ch++) {
                    double a = 0;
                    if (nativeRate || clock % 160 == 0) {
                        a = sample(center - base, ch);
                    } else {
                        double[] weights = TAPS[clock % 160];
                        for (int j = 0; j < weights.length; j++) {
                            int frame = center + j - RADIUS + 1;
                            if (frame >= first && frame < limit) {
                                a += weights[j] * sample(frame - base, ch);
                            }
                        }
                    }
                    sum[out + ch] += gain * a;
                    if (wave.channels == 1) sum[out + 1] += gain * a;
                }
            }
        }
    }

    /** 48 kHz stereo with fixed headroom and a smooth peak knee above 85% FS. */
    private static short limit(double x) {
        double a = Math.abs(x) / 32768;
        if (a > 0.85) a = 0.85 + 0.15 * Math.tanh((a - 0.85) / 0.15);
        return (short) Math.round(Math.copySign(32767 * a, x));
    }

    private static byte[] header(int frames) {
        int n = frames * 4;
        return ByteBuffer.allocate(44).order(ByteOrder.LITTLE_ENDIAN)
                .putInt(0x46464952).putInt(36 + n).putInt(0x45564157)
                .putInt(0x20746d66).putInt(16).putShort((short) 1).putShort((short) 2)
                .putInt(RATE).putInt(RATE * 4).putShort((short) 4).putShort((short) 16)
                .putInt(0x61746164).putInt(n).array();
    }

    private interface Writer { void write(File path) throws IOException; }

    /** Only the serialized app-private owner may write to this directory. */
    private static void publish(File output, long size, Writer writer) throws IOException {
        cancelled();
        check(output != null && !output.exists(), "Choose a new output path");
        File dir = output.getAbsoluteFile().getParentFile();
        check(dir != null && dir.isDirectory() && dir.getUsableSpace() >= size + 1048576,
                "Check the output folder and available storage");
        File temp = File.createTempFile("mix_", ".partial", dir);
        try {
            writer.write(temp);
            cancelled();
            check(!output.exists(), "Destination already exists");
            Files.move(temp.toPath(), output.toPath(), StandardCopyOption.ATOMIC_MOVE);
        } finally {
            if (temp.exists()) Files.deleteIfExists(temp.toPath());
        }
    }

    public static synchronized void render(File source, File nullableTake,
                                           Edit backing, Edit vocal, File output) throws IOException {
        try (Wave music = new Wave(source, MAX_SECONDS);
             Wave voice = nullableTake == null ? null : new Wave(nullableTake, MAX_SECONDS)) {
            Lane a = new Lane(music, backing);
            Lane b = voice == null ? null : new Lane(voice, vocal);
            int frames = Math.max(a.end, b == null ? 0 : b.end);
            check(a.gain > 0 || (b != null && b.gain > 0), "Unmute a lane or raise its level");
            publish(output, 44L + frames * 4L, temp -> {
                double[] sum = new double[BLOCK * 2];
                ByteBuffer pcm = ByteBuffer.allocate(BLOCK * 4).order(ByteOrder.LITTLE_ENDIAN);
                boolean audible = false;
                try (FileOutputStream out = new FileOutputStream(temp)) {
                    out.write(header(frames));
                    for (int pos = 0; pos < frames; pos += BLOCK) {
                        cancelled();
                        int n = Math.min(BLOCK, frames - pos);
                        java.util.Arrays.fill(sum, 0);
                        a.add(sum, pos, n);
                        if (b != null) b.add(sum, pos, n);
                        pcm.clear();
                        for (int i = 0; i < n * 2; i++) {
                            short sample = limit(sum[i]);
                            audible |= sample != 0;
                            pcm.putShort(sample);
                        }
                        out.write(pcm.array(), 0, n * 4);
                    }
                    check(audible, "The mix is silent");
                    out.getFD().sync();
                }
                try (Wave verify = new Wave(temp, MAX_SECONDS + MAX_OFFSET / 1000)) {
                    check(verify.frames == frames && verify.channels == 2 && verify.rate == RATE,
                            "Mix verification failed");
                }
            });
        }
    }

    private static String field(String value) throws IOException {
        String s = value == null ? "" : value.trim();
        check(s.length() <= 120 && StandardCharsets.UTF_8.newEncoder().canEncode(s),
                "Use up to 120 valid characters");
        for (int i = 0; i < s.length(); i++) {
            check(!Character.isISOControl(s.charAt(i)), "Use one line of text");
        }
        return "\"" + s.replace("\\", "\\\\").replace("\"", "\\\"") + "\"";
    }

    private static MessageDigest sha() throws IOException {
        try { return MessageDigest.getInstance("SHA-256"); }
        catch (NoSuchAlgorithmException e) { throw new IOException(e); }
    }

    private static String hex(byte[] bytes) {
        StringBuilder s = new StringBuilder();
        for (byte b : bytes) s.append(Integer.toHexString((b & 255) | 256).substring(1));
        return s.toString();
    }

    private static ZipEntry entry(String name) {
        ZipEntry e = new ZipEntry(name);
        e.setTime(946684800000L);
        return e;
    }

    /** A local, reviewed, opt-in file only. Accept renderer output only, no metadata chunks. */
    public static synchronized void bundle(File mix, String title, String credit, String sourceHash,
                                           boolean consent, File zip) throws IOException {
        check(consent, "Confirm your rights and local packaging choice");
        check(sourceHash != null && sourceHash.matches("[0-9a-f]{64}"), "Missing source provenance");
        String labels = "\"title\":" + field(title) + ",\"credit\":" + field(credit);
        try (Wave audio = new Wave(mix, MAX_SECONDS + MAX_OFFSET / 1000)) {
            check(audio.channels == 2 && audio.rate == RATE && audio.start == 44 &&
                    mix.length() == 44L + audio.frames * 4L, "Choose a rendered Studio mix");
            publish(zip, mix.length() + 65536L, temp -> {
                MessageDigest digest = sha();
                try (FileOutputStream raw = new FileOutputStream(temp);
                     ZipOutputStream out = new ZipOutputStream(raw)) {
                    out.putNextEntry(entry("master.wav"));
                    byte[] bytes = new byte[16384];
                    try (InputStream input = new FileInputStream(mix)) {
                        int n;
                        while ((n = input.read(bytes)) != -1) {
                            cancelled();
                            digest.update(bytes, 0, n);
                            out.write(bytes, 0, n);
                        }
                    }
                    out.closeEntry();
                    String data = "{\"schema\":\"wavezero.discovery/1\"," + labels +
                            ",\"source_sha256\":\"" + sourceHash + "\",\"master_sha256\":\"" +
                            hex(digest.digest()) + "\",\"frames\":" + audio.frames +
                            ",\"sample_rate\":48000,\"status\":\"LOCAL_PACKAGE\"," +
                            "\"consent\":\"I confirm I may include this work for private review. " +
                            "Creating this package does not send it or grant publication rights.\"}\n";
                    out.putNextEntry(entry("review.json"));
                    out.write(data.getBytes(StandardCharsets.UTF_8));
                    out.closeEntry();
                    out.finish();
                    out.flush();
                    raw.getFD().sync();
                }
            });
        }
    }
}

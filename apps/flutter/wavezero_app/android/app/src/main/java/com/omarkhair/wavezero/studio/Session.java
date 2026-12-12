package com.omarkhair.wavezero.studio;

import java.io.*;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.LinkOption;
import java.nio.file.StandardCopyOption;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.time.LocalDateTime;
import java.time.format.DateTimeParseException;
import java.util.*;
import java.util.zip.CRC32;
import java.util.zip.DataFormatException;
import java.util.zip.Inflater;

/**
 * Local WZSESSION v1. Use on a worker thread. Inspect is read-only. Pass only an
 * app-private session root to commit, and only after the person confirms the preview.
 * The three filenames are constants; archive or display strings never become paths.
 */
public final class Session {
    public interface PngDecoder { boolean valid(byte[] png) throws IOException; }

    public final String id, title, kind, createdAt, sourceHash, coverHash;
    public final int channels, frames, rate;
    /** Treat as read-only. Commit checks persisted bytes against the inspected hashes. */
    public final byte[] cover, wav;
    private final byte[] manifest;
    private static final String META = "manifest.json", AUDIO = "source.wav", ART = "cover.png";
    private static final int MIB = 1024 * 1024;

    private static int limit(String name) throws IOException {
        if (name.equals(META)) return 16384;
        if (name.equals(AUDIO)) return 24 * MIB;
        if (name.equals(ART)) return 8 * MIB;
        throw new IOException("Unexpected ZIP entry");
    }

    private static void require(boolean ok, String why) throws IOException {
        if (!ok) throw new IOException(why);
    }

    private static void checkpoint() throws IOException {
        if (Thread.currentThread().isInterrupted()) throw new InterruptedIOException("Import cancelled");
    }

    public static Session inspect(File archive, PngDecoder decoder) throws IOException {
        checkpoint();
        try (RandomAccessFile file = new RandomAccessFile(archive, "r")) {
            Map<String, byte[]> payload = readZip(file);
            return new Session(payload.get(META), payload.get(AUDIO), payload.get(ART), decoder);
        }
    }

    public static Session reopen(File directory, PngDecoder decoder) throws IOException {
        require(Files.isDirectory(directory.toPath(), LinkOption.NOFOLLOW_LINKS), "Missing session");
        Session s = new Session(read(directory, META), read(directory, AUDIO), read(directory, ART), decoder);
        require(directory.getName().equals(s.id), "Session folder mismatch");
        return s;
    }

    private Session(byte[] json, byte[] audio, byte[] png, PngDecoder decoder) throws IOException {
        manifest = json;
        wav = audio;
        cover = png;
        Map<String, Object> m = new Json(json).parse();
        require(m.size() == 7 && "wavezero.session/1".equals(m.get("schema")),
                "Unsupported session. Export WZSESSION version 1.");
        id = string(m, "session_id");
        require(id.matches("[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}"), "Invalid UUID");
        createdAt = string(m, "created_at");
        require(createdAt.matches("[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z")
                && !createdAt.startsWith("0000"), "Expected UTC timestamp");
        try {
            LocalDateTime.parse(createdAt.substring(0, 19));
        } catch (DateTimeParseException e) {
            throw new IOException("Invalid UTC timestamp", e);
        }
        kind = string(m, "kind");
        boolean bench = kind.equals("BENCH_TEST");
        require(bench || kind.equals("EVENT_SESSION"), "Unknown session kind");
        title = string(m, "title");
        require(title.codePointCount(0, title.length()) <= 60
                && !title.matches("[\\s\\p{Z}]*") && !title.matches(".*[\\p{Cc}\\p{Cf}\\p{Cs}].*")
                && !title.contains("://") && !title.toLowerCase(Locale.ROOT).contains("www."),
                "Invalid display title");
        // String.matches with dot wildcards alone would miss embedded line terminators.
        for (int i = 0; i < title.length(); i++) {
            char c = title.charAt(i);
            require(!Character.isISOControl(c) && c != '\u2028' && c != '\u2029', "Invalid display title");
        }
        Map<String, Object> src = descriptor(m, "source", AUDIO, "audio/wav", wav, 7);
        Map<String, Object> art = descriptor(m, "cover", ART, "image/png", cover, 4);
        sourceHash = string(src, "sha256");
        coverHash = string(art, "sha256");
        rate = number(src, "sample_rate");
        channels = number(src, "channels");
        frames = number(src, "frames");
        require((rate == 44100 || rate == 48000) && (channels == 1 || channels == 2),
                "Use 44.1 or 48 kHz mono or stereo PCM");
        require(frames >= (bench ? rate / 2 : rate * 30) && frames <= rate * 60,
                "Session duration outside v1 limits");
        validatePcm();
        validatePng();
        checkpoint();
        require(decoder != null && decoder.valid(cover), "PNG decode failed");
    }

    private static String string(Map<String, Object> obj, String key) throws IOException {
        require(obj.get(key) instanceof String, "Missing or invalid " + key);
        return (String) obj.get(key);
    }

    private static int number(Map<String, Object> obj, String key) throws IOException {
        require(obj.get(key) instanceof Integer, "Missing or invalid " + key);
        return (Integer) obj.get(key);
    }

    @SuppressWarnings("unchecked")
    private static Map<String, Object> descriptor(Map<String, Object> parent, String key,
            String name, String type, byte[] data, int fields) throws IOException {
        require(parent.get(key) instanceof Map, "Missing descriptor");
        Map<String, Object> d = (Map<String, Object>) parent.get(key);
        require(d.size() == fields && name.equals(d.get("name")) && type.equals(d.get("media_type"))
                && number(d, "byte_count") == data.length, "Descriptor mismatch");
        require(hex(sha().digest(data)).equals(d.get("sha256")), "SHA-256 mismatch for " + name);
        return d;
    }

    private static MessageDigest sha() {
        try { return MessageDigest.getInstance("SHA-256"); }
        catch (NoSuchAlgorithmException e) { throw new AssertionError(e); }
    }

    private static String hex(byte[] bytes) {
        StringBuilder s = new StringBuilder(64);
        for (byte b : bytes) s.append(Integer.toHexString(256 | (b & 255)).substring(1));
        return s.toString();
    }

    private void validatePcm() throws IOException {
        ByteBuffer b = ByteBuffer.wrap(wav).order(ByteOrder.LITTLE_ENDIAN);
        require(wav.length >= 44 && b.getInt() == 0x46464952 && b.getInt() == wav.length - 8
                && b.getInt() == 0x45564157 && b.getInt() == 0x20746d66 && b.getInt() == 16
                && b.getShort() == 1 && b.getShort() == channels && b.getInt() == rate
                && b.getInt() == rate * channels * 2 && b.getShort() == channels * 2
                && b.getShort() == 16, "Use canonical 16-bit RIFF PCM");
        // The original FFmpeg bench fixture has a LIST/INFO software tag before data.
        if (b.getInt(36) == 0x5453494c) {
            int size = b.getInt(40);
            require(size >= 12 && size <= 1024 && (size & 1) == 0 && wav.length >= 52 + size
                    && b.getInt(44) == 0x4f464e49 && b.getInt(48) == 0x54465349
                    && (b.getInt(52) == size - 12 || b.getInt(52) == size - 13),
                    "Unexpected RIFF metadata");
            b.position(44 + size);
        }
        require(b.getInt() == 0x61746164 && b.getInt() == frames * channels * 2
                && b.remaining() == frames * channels * 2, "PCM frame count mismatch");
    }

    private void validatePng() throws IOException {
        ByteBuffer b = ByteBuffer.wrap(cover);
        require(cover.length >= 45 && b.getLong() == 0x89504e470d0a1a0aL, "Expected PNG sleeve");
        Inflater pixels = new Inflater();
        try {
            checkChunks(b, pixels);
        } catch (DataFormatException e) {
            throw new IOException("Invalid PNG compression", e);
        } finally {
            pixels.end();
        }
    }

    // Enforce the exact scanline budget (one filter byte per row), including Adam7.
    private static long scanlineBytes(int w, int h, int depth, int type, int interlace) throws IOException {
        int samples;
        switch (type) {
            case 0: case 3: samples = 1; break;
            case 2: samples = 3; break;
            case 4: samples = 2; break;
            case 6: samples = 4; break;
            default: throw new IOException("Unsupported PNG color");
        }
        require((depth == 8 || (depth == 16 && type != 3)
                || (samples == 1 && (depth == 1 || depth == 2 || depth == 4)))
                && interlace <= 1, "Unsupported PNG format");
        int[][] passes = interlace == 0 ? new int[][] {{0,0,1,1}} : new int[][] {
                {0,0,8,8}, {4,0,8,8}, {0,4,4,8}, {2,0,4,4}, {0,2,2,4}, {1,0,2,2}, {0,1,1,2}};
        long total = 0;
        for (int[] pass : passes) {
            int cols = Math.max(0, (w - pass[0] + pass[2] - 1) / pass[2]);
            int rows = Math.max(0, (h - pass[1] + pass[3] - 1) / pass[3]);
            if (cols != 0) total += rows * (1 + (cols * samples * depth + 7) / 8);
        }
        return total;
    }

    private void checkChunks(ByteBuffer b, Inflater pixels) throws IOException, DataFormatException {
        byte[] scratch = new byte[16384];
        long expected = 0, count = 0;
        boolean data = false;
        for (int chunk = 0; chunk < 4096 && b.remaining() >= 12; chunk++) {
            int size = b.getInt(), start = b.position();
            require(size >= 0 && size <= b.remaining() - 8, "Invalid PNG length");
            String type = new String(cover, start, 4, StandardCharsets.US_ASCII);
            CRC32 crc = new CRC32();
            crc.update(cover, start, size + 4);
            b.position(start + size + 4);
            require(crc.getValue() == unsigned(b.getInt()), "PNG CRC mismatch");
            if (chunk == 0) {
                require(type.equals("IHDR") && size == 13, "Missing PNG header");
                int width = b.getInt(16), height = b.getInt(20);
                require(width >= 1 && height >= 1 && width <= 2048 && height <= 2048,
                        "Use a PNG no larger than 2048 x 2048");
                require(cover[26] == 0 && cover[27] == 0, "Unsupported PNG method");
                expected = scanlineBytes(width, height, cover[24] & 255, cover[25] & 255, cover[28] & 255);
            } else if (type.equals("IDAT")) {
                data = true;
                require(size == 0 || !pixels.finished(), "Trailing PNG data");
                pixels.setInput(cover, start + 4, size);
                while (!pixels.needsInput() && !pixels.finished()) {
                    checkpoint();
                    int n = pixels.inflate(scratch);
                    count += n;
                    require(count <= expected && (n > 0 || pixels.finished() || pixels.needsInput()),
                            "Invalid PNG scanline data");
                }
                require(pixels.getRemaining() == 0, "Unused PNG data");
            } else if (type.equals("IEND")) {
                require(size == 0 && data && pixels.finished() && count == expected
                        && !b.hasRemaining(), "Invalid PNG ending");
                return;
            } else {
                require(!data && size <= 1024 && Arrays.asList("PLTE", "tRNS", "gAMA",
                        "cHRM", "sRGB", "pHYs", "sBIT", "bKGD").contains(type),
                        "Export a plain PNG without embedded profiles, text or animation");
            }
        }
        throw new IOException("Missing PNG end or too many chunks");
    }

    // ZIP32 only. Preflight the central directory and all local headers before allocating
    // payloads. No paths, extras, comments, encryption, concatenation, links or overlaps.
    private static long unsigned(int x) { return x & 0xffffffffL; }
    private static int u16(ByteBuffer b) { return b.getShort() & 65535; }

    private static ByteBuffer at(RandomAccessFile f, long off, int length) throws IOException {
        require(off >= 0 && off + length <= f.length(), "Truncated ZIP");
        f.seek(off);
        byte[] bytes = new byte[length];
        f.readFully(bytes);
        return ByteBuffer.wrap(bytes).order(ByteOrder.LITTLE_ENDIAN);
    }

    private static final class Entry {
        int flags, method, packed, size;
        String name;
        long offset, crc, start;
    }

    private static Map<String, byte[]> readZip(RandomAccessFile f) throws IOException {
        long end = f.length() - 22;
        require(end >= 0 && end <= 32 * MIB - 22, "Use a ZIP no larger than 32 MiB");
        ByteBuffer e = at(f, end, 22);
        require(e.getInt() == 0x06054b50 && e.getInt() == 0 && u16(e) == 3
                && u16(e) == 3, "Expected a three-file ZIP");
        long span = unsigned(e.getInt()), directory = unsigned(e.getInt());
        require(directory + span == end && u16(e) == 0, "Invalid ZIP directory");
        long p = directory;
        Set<String> names = new HashSet<>();
        List<Entry> entries = new ArrayList<>();
        for (int n = 0; n < 3; n++) {
            ByteBuffer c = at(f, p, 46);
            require(c.getInt() == 0x02014b50, "Missing ZIP entry");
            c.position(8);
            Entry item = new Entry();
            item.flags = u16(c);
            item.method = u16(c);
            require((item.flags & ~0x808) == 0 && (item.method == 0 || item.method == 8),
                    "Use unencrypted ZIP store or deflate");
            c.position(16);
            item.crc = unsigned(c.getInt());
            item.packed = c.getInt();
            item.size = c.getInt();
            int length = u16(c);
            require(length <= 13 && c.getInt() == 0 && u16(c) == 0, "Unexpected ZIP metadata");
            c.position(38);
            int attrs = c.getInt(), mode = (attrs >>> 16) & 0170000;
            require((mode == 0 || mode == 0100000) && (attrs & 0x18) == 0, "Non-regular ZIP entry");
            item.offset = unsigned(c.getInt());
            item.name = new String(at(f, p + 46, length).array(), StandardCharsets.US_ASCII);
            require(names.add(item.name), "Duplicate ZIP entry");
            // PCM16, 60s, 48 kHz stereo, canonical header and bounded LIST metadata.
            int cap = limit(item.name);
            if (item.name.equals(AUDIO)) cap = Math.min(cap, 60 * 48000 * 4 + 44 + 1032);
            require(item.size > 0 && item.size <= cap && item.packed > 0
                    && (item.method != 0 || item.size == item.packed), "Invalid entry size");
            p += 46 + length;
            entries.add(item);
        }
        require(p == end, "Trailing ZIP directory content");
        entries.sort(Comparator.comparingLong(item -> item.offset));
        p = 0;
        for (Entry item : entries) {
            require(item.offset == p, "ZIP gap or overlapping entries");
            ByteBuffer h = at(f, p, 30);
            require(h.getInt() == 0x04034b50, "Invalid local ZIP signature");
            h.position(6);
            require(u16(h) == item.flags && u16(h) == item.method, "ZIP flags differ");
            h.position(14);
            boolean descriptor = (item.flags & 8) != 0;
            if (descriptor) {
                require(h.getLong() == 0 && h.getInt() == 0, "Invalid ZIP streaming header");
            } else {
                checkSizes(h, item);
            }
            int length = u16(h);
            require(length == item.name.length() && u16(h) == 0
                    && Arrays.equals(at(f, p + 30, length).array(), item.name.getBytes(StandardCharsets.US_ASCII)),
                    "Local ZIP name mismatch");
            item.start = p + 30 + length;
            p = item.start + item.packed;
            if (descriptor) {
                ByteBuffer d = at(f, p, 16);
                require(d.getInt() == 0x08074b50, "Missing data descriptor");
                checkSizes(d, item);
                p += 16;
            }
        }
        require(p == directory, "Invalid ZIP payload extent");
        Map<String, byte[]> data = new HashMap<>();
        for (Entry item : entries) {
            checkpoint();
            f.seek(item.start);
            byte[] payload = new byte[item.size];
            if (item.method == 0) f.readFully(payload);
            else inflate(f, item, payload);
            CRC32 crc = new CRC32();
            crc.update(payload);
            require(crc.getValue() == item.crc, "ZIP CRC mismatch");
            data.put(item.name, payload);
        }
        return data;
    }

    private static void checkSizes(ByteBuffer b, Entry item) throws IOException {
        require(unsigned(b.getInt()) == item.crc && b.getInt() == item.packed
                && b.getInt() == item.size, "Inconsistent ZIP sizes or CRC");
    }

    private static void inflate(RandomAccessFile f, Entry item, byte[] out) throws IOException {
        Inflater inf = new Inflater(true);
        try {
            int remaining = item.packed, written = 0;
            byte[] buf = new byte[16384], probe = new byte[1];
            while (!inf.finished()) {
                checkpoint();
                if (inf.needsInput()) {
                    int n = Math.min(buf.length, remaining);
                    require(n > 0, "Truncated deflate stream");
                    f.readFully(buf, 0, n);
                    remaining -= n;
                    inf.setInput(buf, 0, n);
                }
                int n = written == out.length ? inf.inflate(probe) : inf.inflate(out, written, out.length - written);
                written += n;
                require(written <= out.length && (n > 0 || inf.finished() || inf.needsInput()),
                        "Invalid or overlong deflate stream");
            }
            require(written == out.length && remaining == 0 && inf.getRemaining() == 0, "Deflate size mismatch");
        } catch (DataFormatException e) {
            throw new IOException("Damaged deflate stream", e);
        } finally {
            inf.end();
        }
    }

    // Only the v1 JSON grammar: objects two levels deep, strings and unsigned decimal
    // integers. Reject duplicate decoded keys rather than accepting a parser's last value.
    private static final class Json {
        private final String text;
        private int i;
        Json(byte[] data) throws IOException {
            text = StandardCharsets.UTF_8.newDecoder().decode(ByteBuffer.wrap(data)).toString();
        }
        Map<String, Object> parse() throws IOException {
            Map<String, Object> value = object(0);
            skip();
            require(i == text.length(), "Trailing manifest data");
            return value;
        }
        private void skip() {
            while (i < text.length() && " \t\r\n".indexOf(text.charAt(i)) >= 0) i++;
        }
        private char peek() throws IOException {
            skip();
            require(i < text.length(), "Manifest truncated");
            return text.charAt(i);
        }
        private void take(char c) throws IOException {
            require(peek() == c, "Invalid manifest syntax");
            i++;
        }
        private Map<String, Object> object(int depth) throws IOException {
            require(depth <= 1, "Nested metadata not supported");
            take('{');
            Map<String, Object> map = new HashMap<>();
            while (true) {
                String key = quoted();
                require(map.size() < 7 && !map.containsKey(key), "Unexpected or duplicate field");
                take(':');
                char c = peek();
                Object value;
                if (c == '"') value = quoted();
                else if (c == '{') value = object(depth + 1);
                else {
                    int start = i;
                    while (i < text.length() && text.charAt(i) >= '0' && text.charAt(i) <= '9') i++;
                    require(i > start && i - start <= 9 && (i == start + 1 || c != '0'), "Expected integer");
                    value = Integer.valueOf(text.substring(start, i));
                }
                map.put(key, value);
                if (peek() == '}') { i++; return map; }
                take(',');
            }
        }
        private String quoted() throws IOException {
            take('"');
            StringBuilder value = new StringBuilder();
            while (i < text.length()) {
                char c = text.charAt(i++);
                if (c == '"') return value.toString();
                require(c >= 32, "Control character in manifest");
                if (c == '\\') {
                    require(i < text.length(), "Truncated escape");
                    char esc = text.charAt(i++);
                    if (esc == 'u') {
                        require(i + 4 <= text.length(), "Truncated Unicode escape");
                        String hex = text.substring(i, i + 4);
                        require(hex.matches("[0-9a-fA-F]{4}"), "Bad Unicode escape");
                        c = (char) Integer.parseInt(hex, 16);
                        i += 4;
                    } else {
                        int idx = "\"\\/bfnrt".indexOf(esc);
                        require(idx >= 0, "Invalid escape");
                        c = "\"\\/\b\f\n\r\t".charAt(idx);
                    }
                }
                value.append(c);
            }
            throw new IOException("Unterminated manifest string");
        }
    }

    private static byte[] read(File dir, String name) throws IOException {
        File f = new File(dir, name);
        require(Files.isRegularFile(f.toPath(), LinkOption.NOFOLLOW_LINKS), "Missing session file");
        long size = f.length();
        require(size > 0 && size <= limit(name), "Invalid session file size");
        byte[] data = new byte[(int) size];
        try (DataInputStream input = new DataInputStream(new FileInputStream(f))) {
            input.readFully(data);
            require(input.read() == -1, "File changed during read");
        }
        return data;
    }

    private static void write(File dir, String name, byte[] bytes) throws IOException {
        checkpoint();
        try (FileOutputStream out = new FileOutputStream(new File(dir, name))) {
            out.write(bytes);
            out.getFD().sync();
        }
    }

    private static String fileHash(File dir, String name) throws IOException {
        File f = new File(dir, name);
        require(Files.isRegularFile(f.toPath(), LinkOption.NOFOLLOW_LINKS), "Missing original");
        int remaining = limit(name);
        MessageDigest digest = sha();
        byte[] buf = new byte[16384];
        try (InputStream in = new FileInputStream(f)) {
            int n;
            while ((n = in.read(buf)) >= 0) {
                checkpoint();
                require(n <= remaining, "Original exceeds limit");
                remaining -= n;
                digest.update(buf, 0, n);
            }
        }
        return hex(digest.digest());
    }

    private void verifyFiles(File dir) throws IOException {
        require(Files.isDirectory(dir.toPath(), LinkOption.NOFOLLOW_LINKS)
                && sourceHash.equals(fileHash(dir, AUDIO)) && coverHash.equals(fileHash(dir, ART))
                && new Json(manifest).parse().equals(new Json(read(dir, META)).parse()),
                "Session ID conflict or changed original. Keep the existing copy and re-export.");
    }

    /** No replacement or non-atomic fallback. Only one process should own the private store. */
    public File commit(File root) throws IOException {
        synchronized (Session.class) {
            checkpoint();
            Files.createDirectories(root.toPath());
            require(Files.isDirectory(root.toPath(), LinkOption.NOFOLLOW_LINKS), "Missing private root");
            File target = new File(root, id);
            if (Files.exists(target.toPath(), LinkOption.NOFOLLOW_LINKS)) {
                verifyFiles(target);
                return target;
            }
            require(root.getUsableSpace() >= wav.length + cover.length + manifest.length + MIB,
                    "Insufficient space. Free storage and retry.");
            File stage = Files.createTempDirectory(root.toPath(), ".incoming-").toFile();
            boolean committed = false;
            try {
                write(stage, META, manifest);
                write(stage, AUDIO, wav);
                write(stage, ART, cover);
                verifyFiles(stage);
                checkpoint();
                Files.move(stage.toPath(), target.toPath(), StandardCopyOption.ATOMIC_MOVE);
                committed = true;
                return target;
            } finally {
                if (!committed) {
                    // A failed cleanup remains hidden, never discoverable as a UUID session.
                    for (String name : Arrays.asList(META, AUDIO, ART)) {
                        Files.deleteIfExists(new File(stage, name).toPath());
                    }
                    Files.deleteIfExists(stage.toPath());
                }
            }
        }
    }
}

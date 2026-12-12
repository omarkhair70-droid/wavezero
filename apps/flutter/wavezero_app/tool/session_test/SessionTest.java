import com.omarkhair.wavezero.studio.Session;

import java.awt.image.BufferedImage;
import java.io.*;
import java.nio.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.*;
import java.security.MessageDigest;
import java.util.*;
import java.util.concurrent.*;
import java.util.zip.*;
import javax.imageio.ImageIO;

/** Host regression suite for the unchanged Android importer. No real media or network. */
public final class SessionTest {
    private static final Session.PngDecoder PNG = b -> ImageIO.read(new ByteArrayInputStream(b)) != null;
    private static final String ID = "cff27d93-e9d6-42a4-8fd6-2a4a9cf64391";
    private static final int HZ = 48000;
    private static int checks;

    private static byte[] pcm(int frames, int channels, int seed) {
        int bytes = frames * 2 * channels;
        ByteBuffer w = ByteBuffer.allocate(44 + bytes).order(ByteOrder.LITTLE_ENDIAN);
        w.putInt(0x46464952).putInt(w.capacity() - 8).putLong(0x20746d6645564157L);
        w.putInt(16).putShort((short) 1).putShort((short) channels).putInt(HZ);
        w.putInt(HZ * channels * 2).putShort((short) (channels * 2)).putShort((short) 16);
        w.putInt(0x61746164).putInt(bytes);
        for (int i = 0; i < frames; i++) {
            short value = (short) (((i + seed) % 240 - 120) * 8);
            w.putShort(value);
            if (channels == 2) w.putShort((short) -value);
        }
        return w.array();
    }

    private static byte[] sleeve(int seed) throws IOException {
        BufferedImage image = new BufferedImage(8, 8, BufferedImage.TYPE_INT_RGB);
        image.setRGB(4, 4, 0x123456 + seed);
        ByteArrayOutputStream out = new ByteArrayOutputStream();
        if (!ImageIO.write(image, "png", out)) throw new IOException("Need PNG encoder");
        return out.toByteArray();
    }

    private static String sha(byte[] b) throws Exception {
        StringBuilder s = new StringBuilder();
        for (byte x : MessageDigest.getInstance("SHA-256").digest(b)) {
            s.append(Integer.toHexString(256 | (x & 255)).substring(1));
        }
        return s.toString();
    }

    /** Valid ZIP with streamed deflate entries and signed data descriptors. */
    private static File make(Path target, String kind, int frames, int channels,
            int audioSeed, int coverSeed, String extra) throws Exception {
        byte[] wav = pcm(frames, channels, audioSeed);
        byte[] png = sleeve(coverSeed);
        String manifest = "{\"schema\":\"wavezero.session/1\",\"session_id\":\"" + ID + "\","
                + "\"title\":\"اختبار\",\"created_at\":\"2024-02-29T00:00:00Z\","
                + "\"kind\":\"" + kind + "\",\"source\":{\"name\":\"source.wav\","
                + "\"media_type\":\"audio/wav\",\"byte_count\":" + wav.length + ","
                + "\"sha256\":\"" + sha(wav) + "\",\"channels\":" + channels + ","
                + "\"sample_rate\":" + HZ + ",\"frames\":" + frames + "},"
                + "\"cover\":{\"name\":\"cover.png\",\"media_type\":\"image/png\","
                + "\"byte_count\":" + png.length + ",\"sha256\":\"" + sha(png) + "\"}" + extra + "}";
        try (ZipOutputStream z = new ZipOutputStream(Files.newOutputStream(target))) {
            for (String name : Arrays.asList("cover.png", "source.wav", "manifest.json")) {
                z.putNextEntry(new ZipEntry(name));
                z.write(name.equals("cover.png") ? png : name.equals("source.wav")
                        ? wav : manifest.getBytes(StandardCharsets.UTF_8));
                z.closeEntry();
            }
        }
        return target.toFile();
    }

    private static void check(boolean result, String message) {
        if (!result) throw new AssertionError(message);
        checks++;
        System.out.println("PASS " + message);
    }

    private interface Action { void run() throws Exception; }

    private static void rejects(Action action, String message) throws Exception {
        try {
            action.run();
            throw new AssertionError("Unexpected acceptance / " + message);
        } catch (IOException e) {
            check(true, message + " / " + e.getMessage());
        }
    }

    private static void test(Path temp) throws Exception {
        Path path = temp.resolve("test.wzsession");
        File store = temp.resolve("sessions").toFile();
        Session first = Session.inspect(make(path, "BENCH_TEST", HZ / 2, 1, 0, 0, ""), PNG);
        check(first.id.equals(ID) && first.title.equals("اختبار") && first.frames == HZ / 2
                && first.channels == 1 && !store.exists(), "minimum bench preview, no writes");

        rejects(() -> Session.inspect(make(path, "BENCH_TEST", HZ / 2 - 1, 1, 0, 0, ""), PNG),
                "below minimum bench by one frame");
        rejects(() -> Session.inspect(make(path, "EVENT_SESSION", HZ * 30 - 1, 1, 0, 0, ""), PNG),
                "below minimum event by one frame");
        check(Session.inspect(make(path, "EVENT_SESSION", HZ * 30, 1, 0, 0, ""), PNG).frames == HZ * 30,
                "event minimum");
        check(Session.inspect(make(path, "EVENT_SESSION", HZ * 60, 2, 0, 0, ""), PNG).frames == HZ * 60,
                "event maximum stereo");
        rejects(() -> Session.inspect(make(path, "EVENT_SESSION", HZ * 60 + 1, 2, 0, 0, ""), PNG),
                "above maximum by one frame");
        rejects(() -> Session.inspect(make(path, "BENCH_TEST", HZ / 2, 1, 0, 0,
                ",\"title\":\"silent replacement\""), PNG), "duplicate JSON key");
        rejects(() -> Session.inspect(make(path, "BENCH_TEST", HZ / 2, 1, 0, 0,
                ",\"note\":\"unrelated metadata\""), PNG), "unexpected metadata");

        Session damaged = Session.inspect(make(path, "BENCH_TEST", HZ / 2, 1, 0, 0, ""), PNG);
        damaged.cover[0] ^= 1;
        rejects(() -> damaged.commit(store), "preview changed after validation");
        check(store.list().length == 0, "failed staging removed");

        ExecutorService workers = Executors.newFixedThreadPool(4);
        File output = new File(store, ID);
        try {
            List<Future<File>> results = new ArrayList<>();
            for (int i = 0; i < 8; i++) results.add(workers.submit(() -> first.commit(store)));
            for (Future<File> result : results) {
                if (!result.get().equals(output)) throw new AssertionError("Unexpected directory");
            }
        } finally {
            workers.shutdownNow();
        }
        check(store.list().length == 1, "eight concurrent imports, one private original");
        Session echo = Session.reopen(output, PNG);
        check(echo.sourceHash.equals(first.sourceHash) && Arrays.equals(echo.wav, first.wav)
                && Arrays.equals(echo.cover, first.cover), "reopen exact payloads");
        Session altered = Session.inspect(make(path, "BENCH_TEST", HZ / 2, 1, 1, 0, ""), PNG);
        rejects(() -> altered.commit(store), "same ID changed audio");
        Session revised = Session.inspect(make(path, "BENCH_TEST", HZ / 2, 1, 0, 1, ""), PNG);
        rejects(() -> revised.commit(store), "same ID changed cover");
        check(Session.reopen(output, PNG).sourceHash.equals(first.sourceHash), "conflict preserves original");
    }

    // Run only under a process-local 4 KiB file limit with SIGXFSZ ignored, using a
    // read-only test input. A write must succeed for the manifest and fail for PCM.
    private static void limitedWrite(Path temp, String source) throws Exception {
        Session s = Session.inspect(new File(source), PNG);
        File store = temp.resolve("limited").toFile();
        try {
            s.commit(store);
            throw new AssertionError("File limit absent");
        } catch (IOException e) {
            check(e.getMessage().toLowerCase(Locale.ROOT).contains("file too large"),
                    "actual OS file-size refusal during staging / " + e.getMessage());
        }
        check(store.list().length == 0, "no committed or temporary data after failed write");
    }

    private static void clean(File file) throws IOException {
        if (Files.isDirectory(file.toPath(), LinkOption.NOFOLLOW_LINKS)) {
            for (File child : Objects.requireNonNull(file.listFiles())) clean(child);
        }
        Files.delete(file.toPath());
    }

    public static void main(String[] args) throws Exception {
        ImageIO.setUseCache(false);
        Path temp = Files.createTempDirectory("wz-import-test-");
        try {
            if (args.length == 1) limitedWrite(temp, args[0]);
            else test(temp);
            System.out.println("PASS " + checks + " JVM checks");
        } finally {
            clean(temp.toFile());
        }
    }
}

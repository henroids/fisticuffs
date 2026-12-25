package io.github.fncreborn.android;

import android.content.Context;

import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.IOException;
import java.lang.reflect.Constructor;
import java.lang.reflect.Field;
import java.net.InetAddress;
import java.net.ServerSocket;
import java.net.Socket;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.nio.channels.FileChannel;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.security.MessageDigest;
import java.util.Arrays;
import java.util.HexFormat;
import java.util.zip.ZipEntry;
import java.util.zip.ZipOutputStream;

/** The app's own code on a computer: updates, the game pack and the disc installer. Run by tests/run.sh. */
final class AppTests {
    private static final int SECTOR = 2048;
    private static final int GAME_XEX_SIZE = 16887808;
    private static int failures;

    private interface Test {
        void run() throws Exception;
    }

    public static void main(String[] args) throws Exception {
        test("update: the newest usable release", AppTests::newestRelease);
        test("update: a good download", AppTests::goodDownload);
        test("update: damaged, cut off and too long downloads", AppTests::badDownloads);
        test("game pack: install, older pack, other app version", AppTests::gamePacks);
        test("game pack: wrong files leave the installed pack alone", AppTests::wrongPacks);
        test("disc: files that are not the game", AppTests::wrongDiscs);
        test("disc: too little space", AppTests::noSpace);
        System.exit(failures == 0 ? 0 : 1);
    }

    private static void test(String name, Test test) {
        try {
            test.run();
            System.out.println("ok      " + name);
        } catch (Exception | AssertionError e) {
            failures++;
            System.out.println("FAILED  " + name);
            e.printStackTrace(System.out);
        }
    }

    private static void same(Object expected, Object found) {
        if (!expected.equals(found)) {
            throw new AssertionError("expected " + expected + ", found " + found);
        }
    }

    private static void refused(String message, Test test) throws Exception {
        try {
            test.run();
        } catch (IOException e) {
            if (!String.valueOf(e.getMessage()).contains(message)) {
                throw new AssertionError("expected \"" + message + "\"", e);
            }
            return;
        }
        throw new AssertionError("not refused: " + message);
    }

    private static Path folder() throws IOException {
        return Files.createTempDirectory(Path.of(System.getProperty("java.io.tmpdir")), "test");
    }

    // --- Updates

    private static String release(String tag, boolean draft, String url, String digest) {
        return "{\"tag_name\":\"" + tag + "\",\"draft\":" + draft
                + ",\"body\":\"New things <!-- pack-abi: 0a1b -->\",\"assets\":[{\"browser_download_url\":\""
                + url + "\",\"digest\":\"" + digest + "\",\"size\":5}]}";
    }

    private static void newestRelease() throws Exception {
        String home = "https://github.com/henroids/fisticuffs/releases/download/";
        String good = home + "f/a.apk";
        String all = "[" + String.join(",",
                release("f9", false, good, "sha256:09"),
                release("f51", false, good, "sha256:51"),
                release("f100", false, good, "sha256:10"),
                release("f52", false, good, "sha256:52"),
                release("f101", true, good, "sha256:11"),
                release("v102", false, good, "sha256:12"),
                release("f103", false, "https://example.com/a.apk", "sha256:13"),
                release("f104", false, home + "f/a.zip", "sha256:14"),
                release("f105", false, good, "")) + "]";
        Updater.Release found = Updater.newest(all, 50);
        same(100, found.build);
        same("0a1b", found.packAbi);
        same("New things", found.notes);
        same(true, Updater.newest(all, 100) == null);
        same(true, Updater.newest("[]", 50) == null);
    }

    /** Downloads what a made-up PC sends, when the release promised something else or the same. */
    private static File download(Context context, byte[] promised, byte[] sent) throws Exception {
        Updater.Release release = new Updater.Release();
        release.build = 51;
        Constructor<PcShare> pc = PcShare.class.getDeclaredConstructor(InetAddress.class, String.class);
        pc.setAccessible(true);
        set(release, "pc", pc.newInstance(InetAddress.getLoopbackAddress(), "{}"));
        set(release, "size", (long) promised.length);
        set(release, "sha256", HexFormat.of().formatHex(
                MessageDigest.getInstance("SHA-256").digest(promised)));
        Field port = PcShare.class.getDeclaredField("PORT");
        port.setAccessible(true);
        try (ServerSocket server = new ServerSocket(port.getInt(null), 1, InetAddress.getLoopbackAddress())) {
            Thread sender = new Thread(() -> {
                try (Socket socket = server.accept()) {
                    while (socket.getInputStream().read() != '\n') {
                        // The request's line.
                    }
                    socket.getOutputStream().write(sent);
                } catch (IOException e) {
                    // The app stopped reading, as it should with a file that is too long.
                }
            });
            sender.start();
            try {
                return Updater.download(context, release, percent -> { });
            } finally {
                sender.join();
            }
        }
    }

    private static void set(Object object, String name, Object value) throws Exception {
        Field field = object.getClass().getDeclaredField(name);
        field.setAccessible(true);
        field.set(object, value);
    }

    private static void goodDownload() throws Exception {
        byte[] app = new byte[200_000];
        Arrays.fill(app, (byte) 7);
        File file = download(new Context(folder().toFile()), app, app);
        same(true, Arrays.equals(app, Files.readAllBytes(file.toPath())));
    }

    private static void badDownloads() throws Exception {
        byte[] app = new byte[200_000];
        byte[] changed = app.clone();
        changed[100_000] = 1;
        for (byte[] sent : new byte[][] {changed, Arrays.copyOf(app, 150_000), Arrays.copyOf(app, 250_000)}) {
            Context context = new Context(folder().toFile());
            refused("damaged", () -> download(context, app, sent));
            same(0, new File(context.getCacheDir(), "update").list().length);
        }
    }

    // --- Game pack

    /** The start of a library: enough for the app to see what processor it is for. */
    private static byte[] library(int machine) {
        byte[] head = new byte[64];
        head[0] = 0x7f;
        head[1] = 'E';
        head[2] = 'L';
        head[3] = 'F';
        head[18] = (byte) machine;
        return head;
    }

    private static ByteArrayInputStream pack(String info, byte[] library, String... others) throws IOException {
        ByteArrayOutputStream bytes = new ByteArrayOutputStream();
        try (ZipOutputStream zip = new ZipOutputStream(bytes)) {
            if (info != null) {
                zip.putNextEntry(new ZipEntry("pack.txt"));
                zip.write(info.getBytes(StandardCharsets.UTF_8));
            }
            if (library != null) {
                zip.putNextEntry(new ZipEntry("libmain.so"));
                zip.write(library);
            }
            for (String other : others) {
                zip.putNextEntry(new ZipEntry(other));
                zip.write(1);
            }
        }
        return new ByteArrayInputStream(bytes.toByteArray());
    }

    private static void gamePacks() throws Exception {
        Path folder = folder();
        Context context = new Context(folder.toFile());
        same(GamePack.State.MISSING, GamePack.state(context));
        GamePack.install(context, pack("abi=aaaa\nsource=old\nbuild=40", library(183)));
        same(GamePack.State.OLD, GamePack.state(context));
        same(true, GamePack.usable(context));
        GamePack.install(context, pack("abi=aaaa\nsource=bbbb\nbuild=50", library(183), "../../outside.txt"));
        same(GamePack.State.CURRENT, GamePack.state(context));
        same("50", GamePack.build(context));
        same(false, Files.exists(folder.resolve("outside.txt")));
        // As after an app update that needs a new pack.
        Files.writeString(folder.resolve("files/game_pack/pack.txt"), "abi=other");
        same(GamePack.State.INCOMPATIBLE, GamePack.state(context));
        same(false, GamePack.usable(context));
    }

    private static void wrongPacks() throws Exception {
        String info = "abi=aaaa\nsource=bbbb\nbuild=50";
        Context context = new Context(folder().toFile());
        GamePack.install(context, pack(info, library(183)));
        refused("not a game pack", () -> GamePack.install(context, new ByteArrayInputStream(new byte[99])));
        refused("not a game pack", () -> GamePack.install(context, pack(null, library(183))));
        refused("not a game pack", () -> GamePack.install(context, pack(info, null)));
        refused("not a game pack", () -> GamePack.install(context, pack(info, library(62))));
        refused("does not match", () -> GamePack.install(context, pack("abi=other", library(183))));
        same(GamePack.State.CURRENT, GamePack.state(context));
        same(1, context.getFilesDir().list().length);
    }

    // --- Disc installer

    /** A disc image with one file in it, of zeros. */
    private static FileChannel disc(String name, int size, long length) throws IOException {
        Path path = folder().resolve("disc.iso");
        ByteBuffer header = ByteBuffer.allocate(3 * SECTOR).order(ByteOrder.LITTLE_ENDIAN);
        header.put("MICROSOFT*XBOX*MEDIA".getBytes(StandardCharsets.US_ASCII));
        header.putInt(33).putInt(SECTOR);
        header.position(SECTOR);
        header.putShort((short) 0).putShort((short) 0).putInt(35).putInt(size).put((byte) 0);
        header.put((byte) name.length()).put(name.getBytes(StandardCharsets.US_ASCII));
        header.rewind();
        try (var file = new java.io.RandomAccessFile(path.toFile(), "rw")) {
            file.setLength(length);
            file.getChannel().write(header, 32L * SECTOR);
        }
        return FileChannel.open(path);
    }

    private static void refusedDisc(String message, String name, int size, long length) throws Exception {
        File game = folder().resolve("game").toFile();
        try (FileChannel disc = disc(name, size, length)) {
            refused(message, () -> new IsoInstaller().install(disc, game));
        }
        same(false, new File(game, "default.xex").exists());
    }

    private static void wrongDiscs() throws Exception {
        long whole = 35L * SECTOR + GAME_XEX_SIZE;
        Path text = Files.writeString(folder().resolve("a.iso"), "not a disc");
        try (FileChannel file = FileChannel.open(text)) {
            refused("not an Xbox 360 disc image", () -> new IsoInstaller().install(file, folder().toFile()));
        }
        refusedDisc("not a game disc", "readme.txt", 10, whole);
        refusedDisc("different game", "default.xex", 1000, whole);
        refusedDisc("different release", "default.xex", GAME_XEX_SIZE, whole);
        refusedDisc("ends unexpectedly", "default.xex", GAME_XEX_SIZE, whole - 5000);
        refusedDisc("unsafe file name", "../default.xex", GAME_XEX_SIZE, whole);
    }

    private static void noSpace() throws Exception {
        File full = new File(folder().toFile(), "game") {
            @Override
            public long getUsableSpace() {
                return GAME_XEX_SIZE - 1;
            }
        };
        try (FileChannel disc = disc("default.xex", GAME_XEX_SIZE, 35L * SECTOR + GAME_XEX_SIZE)) {
            refused("Not enough free space", () -> new IsoInstaller().install(disc, full));
        }
        same(0, full.list().length);
    }
}

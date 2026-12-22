package io.github.fncreborn.android;

import android.content.Context;

import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.util.Properties;
import java.util.zip.ZipEntry;
import java.util.zip.ZipInputStream;

/**
 * The game pack: libmain.so, the code recompiled from the player's own disc,
 * made on his PC by scripts/build.sh. The app is published without it, so it is
 * imported once and kept in private storage, where app updates leave it alone.
 * pack.txt names what it was built against (scripts/pack-ids.sh): "abi" has to
 * be the app's, or the engine and the game code would disagree about memory
 * layouts; "source" only differs when a newer pack could be built.
 */
final class GamePack {
    private static final String LIBRARY = "libmain.so", INFO = "pack.txt";
    private static final long MAX_BYTES = 1L << 30;

    enum State { MISSING, INCOMPATIBLE, OLD, CURRENT }

    private GamePack() {}

    private static File folder(Context context) {
        return new File(context.getFilesDir(), "game_pack");
    }

    static File library(Context context) {
        return new File(folder(context), LIBRARY);
    }

    static State state(Context context) {
        Properties info = info(folder(context));
        if (!library(context).isFile() || info == null) {
            return State.MISSING;
        }
        if (!BuildConfig.PACK_ABI.equals(info.getProperty("abi"))) {
            return State.INCOMPATIBLE;
        }
        return BuildConfig.PACK_SOURCE.equals(info.getProperty("source"))
                ? State.CURRENT : State.OLD;
    }

    static boolean usable(Context context) {
        State state = state(context);
        return state == State.OLD || state == State.CURRENT;
    }

    /** The build the pack was made with, or "none". */
    static String build(Context context) {
        Properties info = info(folder(context));
        return info != null ? info.getProperty("build", "?") : "none";
    }

    /** What the installed pack was built against, or "" without one. */
    static String abi(Context context) {
        Properties info = info(folder(context));
        return info != null ? info.getProperty("abi", "") : "";
    }

    static void install(Context context, InputStream zip) throws IOException {
        File staging = new File(context.getFilesDir(), "game_pack.new");
        delete(staging);
        if (!staging.mkdirs()) {
            throw new IOException("Could not create " + staging + ".");
        }
        try {
            long total = 0;
            byte[] buffer = new byte[1 << 16];
            try (ZipInputStream in = new ZipInputStream(zip)) {
                for (ZipEntry entry; (entry = in.getNextEntry()) != null; ) {
                    // Only these two names, so nothing lands anywhere else.
                    String name = entry.getName();
                    if (!name.equals(LIBRARY) && !name.equals(INFO)) {
                        continue;
                    }
                    try (FileOutputStream out = new FileOutputStream(new File(staging, name))) {
                        for (int count; (count = in.read(buffer)) > 0; ) {
                            total += count;
                            if (total > MAX_BYTES) {
                                throw new IOException("This is not a game pack (too large).");
                            }
                            out.write(buffer, 0, count);
                        }
                    }
                }
            }
            File library = new File(staging, LIBRARY);
            Properties info = info(staging);
            if (info == null || !isArm64Library(library)) {
                throw new IOException("This is not a game pack. Pick Fisticuffs-game.zip, which "
                        + "the build on your PC puts in Downloads.");
            }
            if (!BuildConfig.PACK_ABI.equals(info.getProperty("abi"))) {
                throw new IOException("This game pack (build " + info.getProperty("build", "?")
                        + ") does not match this version of the app. Update the app and build "
                        + "the pack again, so both are the newest.");
            }
            library.setReadOnly();
            delete(folder(context));
            if (!staging.renameTo(folder(context))) {
                throw new IOException("Could not install the game pack.");
            }
        } finally {
            delete(staging);
        }
    }

    private static boolean isArm64Library(File file) throws IOException {
        byte[] head = new byte[20];
        if (!file.isFile()) {
            return false;
        }
        try (InputStream in = new FileInputStream(file)) {
            // An ELF file for machine 183, AArch64.
            return in.readNBytes(head, 0, head.length) == head.length && head[0] == 0x7f
                    && head[1] == 'E' && head[2] == 'L' && head[3] == 'F'
                    && (head[18] & 0xff) == 183 && head[19] == 0;
        }
    }

    private static Properties info(File folder) {
        File file = new File(folder, INFO);
        if (!file.isFile()) {
            return null;
        }
        Properties info = new Properties();
        try (InputStream in = new FileInputStream(file)) {
            info.load(in);
        } catch (IOException | IllegalArgumentException e) {
            return null;
        }
        return info;
    }

    private static void delete(File folder) {
        File[] files = folder.listFiles();
        if (files != null) {
            for (File file : files) {
                file.delete();
            }
        }
        folder.delete();
    }
}

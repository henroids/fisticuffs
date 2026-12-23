// Modified for Fisticuffs (see NOTICE).
package io.github.fncreborn.android;

import android.content.Context;
import android.os.Build;
import android.os.Environment;

import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;

/**
 * Where the game files, saves, settings and log live on the device. The game
 * files go to the app's private storage: shared storage is read through
 * Android's FUSE layer, which made streamed sound and cutscenes run dry. Saves,
 * settings and the log stay in the Fisticuffs folder, where the user can reach
 * them. (Upstream's FNC Reborn Android uses FNCReborn; the two don't share.)
 */
final class Storage {
    private Storage() {}

    /** True when the app may use a folder the user can reach with a file manager. */
    static boolean hasAllFilesAccess() {
        return Build.VERSION.SDK_INT < Build.VERSION_CODES.R || Environment.isExternalStorageManager();
    }

    /**
     * The Fisticuffs folder: /sdcard/Fisticuffs once "all files access" is
     * granted, otherwise the app's own external folder (reachable over USB).
     */
    static File home(Context context) {
        if (hasAllFilesAccess()) {
            return new File(Environment.getExternalStorageDirectory(), "Fisticuffs");
        }
        File own = context.getExternalFilesDir(null);
        return own != null ? own : context.getFilesDir();
    }

    static File gameFolder(Context context) {
        return new File(context.getFilesDir(), "game");
    }

    /** Where versions up to 0.1.1 installed the game files; null when there is no copy there. */
    static File oldGameFolder(Context context) {
        File old = new File(home(context), "game");
        return new File(old, "default.xex").isFile() ? old : null;
    }

    static boolean isGameInstalled(Context context) {
        return new File(gameFolder(context), "default.xex").isFile();
    }

    /** Creates the folder and, on first use, the settings file from the bundled template. */
    static void prepare(Context context) throws IOException {
        File home = home(context);
        if (!home.isDirectory() && !home.mkdirs()) {
            throw new IOException("Could not create " + home);
        }
        File config = new File(home, "FNCReborn.toml");
        if (config.exists()) {
            // Build 51's Memory test, which is gone; left on, it could damage textures.
            String text = new String(Files.readAllBytes(config.toPath()), StandardCharsets.UTF_8);
            String without = text.replaceAll("(?m)^clear_memory_page_state\\b.*\\R?", "");
            if (!without.equals(text)) {
                Files.write(config.toPath(), without.getBytes(StandardCharsets.UTF_8));
            }
            return;
        }
        try (InputStream in = context.getAssets().open("FNCReborn.toml");
                FileOutputStream out = new FileOutputStream(config)) {
            String text = new String(in.readAllBytes(), StandardCharsets.UTF_8)
                    .replace("@HOME@", home.getAbsolutePath());
            out.write(text.getBytes(StandardCharsets.UTF_8));
        }
    }
}

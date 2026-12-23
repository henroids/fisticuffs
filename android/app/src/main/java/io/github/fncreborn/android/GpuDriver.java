package io.github.fncreborn.android;

import android.content.Context;
import android.content.SharedPreferences;

import org.json.JSONException;
import org.json.JSONObject;

import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.zip.ZipEntry;
import java.util.zip.ZipInputStream;

/**
 * The user's own Vulkan drivers (usually Mesa Turnip for Adreno GPUs), in the
 * package format other Android emulators use: a zip with a meta.json naming
 * the driver library, and the library itself. Each stays in a folder of its own in
 * the app's private storage, the only place Android lets an app load code from,
 * until the user deletes it. One of them, or the system's, is in use.
 */
final class GpuDriver {
    private static final long MAX_PACKAGE_BYTES = 512L << 20;
    private static final int MAX_FILES = 64;

    private GpuDriver() {}

    private static SharedPreferences settings(Context context) {
        return context.getSharedPreferences("gpu", Context.MODE_PRIVATE);
    }

    private static File root(Context context) {
        return new File(context.getFilesDir(), "gpu_drivers");
    }

    /** The folders of all installed drivers, by name. */
    static List<File> installed(Context context) {
        // Up to build 44 there was room for one.
        File single = new File(context.getFilesDir(), "gpu_driver");
        if (single.isDirectory()) {
            File moved = new File(root(context), "1");
            root(context).mkdirs();
            if (!moved.exists() && single.renameTo(moved)) {
                use(context, moved);
            }
        }
        List<File> drivers = new ArrayList<>();
        File[] folders = root(context).listFiles();
        if (folders != null) {
            for (File folder : folders) {
                if (library(folder) != null) {
                    drivers.add(folder);
                }
            }
        }
        drivers.sort(Comparator.comparing(GpuDriver::displayName, String.CASE_INSENSITIVE_ORDER));
        return drivers;
    }

    /** The folder of the driver in use, or null for the system driver. */
    static File current(Context context) {
        // First, because this can select the driver of an older build.
        List<File> drivers = installed(context);
        String name = settings(context).getString("driver", "");
        for (File folder : drivers) {
            if (folder.getName().equals(name)) {
                return folder;
            }
        }
        return null;
    }

    /** From now on the game runs with this driver, null for the system's. */
    static void use(Context context, File folder) {
        settings(context).edit().putString("driver", folder == null ? "" : folder.getName())
                .apply();
    }

    static void delete(File folder) {
        deleteRecursively(folder);
    }

    /** The library of the driver in use, or null for the system driver. */
    static File library(Context context) {
        File folder = current(context);
        return folder == null ? null : library(folder);
    }

    private static File library(File folder) {
        JSONObject meta = readMeta(folder);
        if (meta == null) {
            return null;
        }
        File library = new File(folder, meta.optString("libraryName"));
        return library.isFile() ? library : null;
    }

    /** A name to show for the driver in use, or null for the system driver. */
    static String displayName(Context context) {
        File folder = current(context);
        return folder == null ? null : displayName(folder);
    }

    static String displayName(File folder) {
        JSONObject meta = readMeta(folder);
        if (meta == null) {
            return folder.getName();
        }
        String name = meta.optString("name");
        String version = meta.optString("driverVersion");
        if (name.isEmpty()) {
            name = meta.optString("libraryName");
        }
        return version.isEmpty() ? name : name + " (" + version + ")";
    }

    /** Adds the package read from zip to the drivers, and uses it. */
    static void install(Context context, InputStream zip) throws IOException {
        File staging = new File(context.getFilesDir(), "gpu_driver.new");
        deleteRecursively(staging);
        if (!staging.mkdirs()) {
            throw new IOException("Could not create " + staging + ".");
        }
        try {
            long total = 0;
            int files = 0;
            byte[] buffer = new byte[1 << 16];
            try (ZipInputStream in = new ZipInputStream(zip)) {
                for (ZipEntry entry; (entry = in.getNextEntry()) != null; ) {
                    if (entry.isDirectory()) {
                        continue;
                    }
                    // Names come from the package: keep only the file name, so
                    // nothing can be written outside the driver folder.
                    String name = new File(entry.getName()).getName();
                    if (name.isEmpty() || name.equals(".") || name.equals("..")) {
                        continue;
                    }
                    if (++files > MAX_FILES) {
                        throw new IOException("This is not a GPU driver package (too many files).");
                    }
                    try (FileOutputStream out = new FileOutputStream(new File(staging, name))) {
                        for (int count; (count = in.read(buffer)) > 0; ) {
                            total += count;
                            if (total > MAX_PACKAGE_BYTES) {
                                throw new IOException("This is not a GPU driver package (too large).");
                            }
                            out.write(buffer, 0, count);
                        }
                    }
                }
            }
            JSONObject meta = readMeta(staging);
            if (meta == null || meta.optString("libraryName").isEmpty()) {
                throw new IOException("This is not a GPU driver package: it has no meta.json "
                        + "naming a driver library.");
            }
            if (!new File(staging, meta.optString("libraryName")).isFile()) {
                throw new IOException("The driver package does not contain "
                        + meta.optString("libraryName") + ".");
            }
            // The same driver again replaces the one that is there.
            File target = null;
            int highest = 0;
            for (File folder : installed(context)) {
                if (displayName(folder).equals(displayName(staging))) {
                    target = folder;
                }
            }
            File[] taken = root(context).listFiles();
            for (File folder : taken != null ? taken : new File[0]) {
                if (folder.getName().matches("[0-9]{1,6}")) {
                    highest = Math.max(highest, Integer.parseInt(folder.getName()));
                }
            }
            if (target == null) {
                target = new File(root(context), String.valueOf(highest + 1));
            }
            root(context).mkdirs();
            deleteRecursively(target);
            if (!staging.renameTo(target)) {
                throw new IOException("Could not install the driver.");
            }
            use(context, target);
        } finally {
            deleteRecursively(staging);
        }
    }

    /**
     * The TU_DEBUG value to start the game with ("" for none). It only means
     * something to Mesa Turnip drivers; others ignore it.
     */
    static String turnipMode(Context context) {
        return settings(context).getString("turnip_debug", "");
    }

    static void setTurnipMode(Context context, String mode) {
        settings(context).edit().putString("turnip_debug", mode).apply();
    }

    /**
     * What a test turns off in a Mesa Turnip driver: first in how it turns shaders into
     * code for the chip (IR3_SHADER_DEBUG), then in how it draws (TU_DEBUG). To find out
     * why lights are red on an Adreno 722; to be removed once we know. The first turns off
     * everything that the others do.
     */
    private static final String[][] DRIVER_TESTS = {
        {"", ""},
        {"nopreamble,nouboopt,nodescprefetch,fullsync,fullnop,expandrpt,noaliastex",
            "syncdraw,flushall,nolrz,noubwc"},
        {"nopreamble,nouboopt,nodescprefetch", ""},
        {"fullsync,fullnop,expandrpt,noaliastex", ""},
        {"", "syncdraw,flushall,nolrz,noubwc"},
    };

    /** The number of the test, 0 for none. */
    static int driverTest(Context context) {
        return settings(context).getInt("driver_test", 0);
    }

    static void nextDriverTest(Context context) {
        settings(context).edit()
                .putInt("driver_test", (driverTest(context) + 1) % DRIVER_TESTS.length).apply();
    }

    /** For IR3_SHADER_DEBUG, "" for nothing. */
    static String shaderDebug(Context context) {
        return DRIVER_TESTS[driverTest(context)][0];
    }

    /** For TU_DEBUG, "" for nothing. */
    static String turnipDebug(Context context) {
        String mode = turnipMode(context);
        String test = DRIVER_TESTS[driverTest(context)][1];
        return mode + (mode.isEmpty() || test.isEmpty() ? "" : ",") + test;
    }

    private static JSONObject readMeta(File folder) {
        File meta = new File(folder, "meta.json");
        if (!meta.isFile()) {
            return null;
        }
        try {
            return new JSONObject(new String(Files.readAllBytes(meta.toPath()), StandardCharsets.UTF_8));
        } catch (IOException | JSONException e) {
            return null;
        }
    }

    private static void deleteRecursively(File file) {
        File[] children = file.listFiles();
        if (children != null) {
            for (File child : children) {
                deleteRecursively(child);
            }
        }
        file.delete();
    }
}

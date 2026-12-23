package io.github.fncreborn.android;

import android.content.Context;
import android.util.Log;

import java.io.File;
import java.io.IOException;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.StandardOpenOption;
import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.Date;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.TreeMap;

/**
 * One folder per game start, runs/&lt;date_time&gt;/ next to the saves: run.txt with
 * the build, device, driver and every setting, and that run's log. The game
 * appends to one FNCReborn.log, so the log of the previous run is moved to its
 * folder when the next run starts. runs/sessions.txt has one line per start.
 */
final class RunArchive {
    static final String LOG = "FNCReborn";
    private static final String TAG = "FNCReborn";
    private static final int KEEP = 12;
    private static final long MAX_SESSIONS_BYTES = 256 << 10;

    private RunArchive() {}

    static File folder(Context context) {
        return new File(Storage.home(context), "runs");
    }

    static File sessions(Context context) {
        return new File(folder(context), "sessions.txt");
    }

    /** The kept runs, oldest first. */
    static List<File> runs(Context context) {
        File[] found = folder(context).listFiles(File::isDirectory);
        List<File> runs = new ArrayList<>(found != null ? Arrays.asList(found)
                : Collections.emptyList());
        // Their names are dates, so this is by age.
        runs.sort((a, b) -> a.getName().compareTo(b.getName()));
        return runs;
    }

    /** The newest run's log: FNCReborn.log and, for a very long one, FNCReborn.1.log and on. */
    static List<File> currentLogs(Context context) {
        File[] logs = Storage.home(context).listFiles((dir, name) ->
                name.matches(LOG + "(\\.\\d+)?\\.log"));
        return logs != null ? Arrays.asList(logs) : Collections.emptyList();
    }

    /** Called before the game's own code starts. Never keeps the game from starting. */
    static void startRun(Context context, String appInfo) {
        try {
            storePreviousLog(context);
            File run = new File(folder(context), stamp(new Date()));
            if (!run.isDirectory() && !run.mkdirs()) {
                throw new IOException("Could not create " + run);
            }
            String changes = changedSettings(context) + " | " + launcherSettings(context);
            write(new File(run, "run.txt"), appInfo + "\n" + "Started: " + run.getName() + "\n"
                    + "Settings: " + changes + "\n\n--- FNCReborn.toml ---\n" + settingsFile(context));
            File sessions = sessions(context);
            if (sessions.length() > MAX_SESSIONS_BYTES) {
                File old = new File(folder(context), "sessions.old.txt");
                old.delete();
                sessions.renameTo(old);
            }
            Files.write(sessions.toPath(), (run.getName() + " | " + appInfo + " | " + changes + "\n")
                    .getBytes(StandardCharsets.UTF_8), StandardOpenOption.CREATE,
                    StandardOpenOption.APPEND);
            List<File> runs = runs(context);
            for (int i = 0; i < runs.size() - KEEP; i++) {
                delete(runs.get(i));
            }
        } catch (IOException | RuntimeException e) {
            Log.w(TAG, "Could not archive the previous run", e);
        }
    }

    private static void storePreviousLog(Context context) throws IOException {
        List<File> logs = currentLogs(context);
        if (logs.isEmpty()) {
            return;
        }
        List<File> runs = runs(context);
        File previous = runs.isEmpty() ? null : runs.get(runs.size() - 1);
        if (previous == null || new File(previous, LOG + ".log").exists()) {
            // A log from before there were run folders.
            long newest = 0;
            for (File log : logs) {
                newest = Math.max(newest, log.lastModified());
            }
            previous = new File(folder(context), stamp(new Date(newest)) + "_earlier");
            if (!previous.isDirectory() && !previous.mkdirs()) {
                throw new IOException("Could not create " + previous);
            }
        }
        for (File log : logs) {
            if (!log.renameTo(new File(previous, log.getName()))) {
                Log.w(TAG, "Could not move " + log);
            }
        }
    }

    /** What FNCReborn.toml has that differs from the settings the app came with. */
    static String changedSettings(Context context) {
        Map<String, String> defaults;
        try (InputStream in = context.getAssets().open("FNCReborn.toml")) {
            defaults = parse(new String(in.readAllBytes(), StandardCharsets.UTF_8));
        } catch (IOException e) {
            return "defaults unreadable";
        }
        List<String> changes = new ArrayList<>();
        Map<String, String> now = parse(settingsFile(context));
        for (Map.Entry<String, String> entry : now.entrySet()) {
            if (!entry.getKey().equals("log_file")
                    && !entry.getValue().equals(defaults.get(entry.getKey()))) {
                changes.add(entry.getKey() + "=" + entry.getValue());
            }
        }
        for (String key : defaults.keySet()) {
            if (!now.containsKey(key)) {
                changes.add(key + " missing");
            }
        }
        return changes.isEmpty() ? "all defaults" : String.join(", ", changes);
    }

    /** The settings the launcher keeps itself, outside FNCReborn.toml. */
    static String launcherSettings(Context context) {
        String turnip = GpuDriver.turnipMode(context);
        String switches = GpuDriver.shaderDebug(context).replace(',', '+');
        String audio = GameActivity.audioDriver(context);
        return "turnip=" + (turnip.isEmpty() ? "automatic" : turnip)
                + ", shader_switches=" + (switches.isEmpty() ? "none" : switches)
                + ", performance_hints=" + FramePerformance.enabled(context)
                + ", fps_counter=" + GameActivity.fpsCounter(context)
                + ", audio=" + (audio.isEmpty() ? "aaudio" : audio)
                + ", touch=" + GameActivity.touchControls(context);
    }

    static String settingsFile(Context context) {
        try {
            return new String(Files.readAllBytes(new File(Storage.home(context), "FNCReborn.toml")
                    .toPath()), StandardCharsets.UTF_8);
        } catch (IOException e) {
            return "";
        }
    }

    /** The key = value lines of a settings file, without comments. */
    static Map<String, String> parse(String toml) {
        Map<String, String> values = new TreeMap<>();
        for (String line : toml.split("\n")) {
            line = line.trim();
            int equals = line.indexOf('=');
            if (line.startsWith("#") || equals < 1) {
                continue;
            }
            String value = line.substring(equals + 1).trim();
            int end = value.startsWith("\"") ? value.indexOf('"', 1) + 1 : value.indexOf('#');
            values.put(line.substring(0, equals).trim(),
                    end > 0 ? value.substring(0, end).trim() : value);
        }
        return values;
    }

    static String stamp(Date date) {
        return new SimpleDateFormat("yyyy-MM-dd_HH-mm-ss", Locale.ROOT).format(date);
    }

    private static void write(File file, String text) throws IOException {
        Files.write(file.toPath(), text.getBytes(StandardCharsets.UTF_8));
    }

    /** Removes one run folder, which only has files in it. */
    private static void delete(File run) {
        File[] files = run.listFiles();
        if (files != null) {
            for (File file : files) {
                file.delete();
            }
        }
        run.delete();
    }
}

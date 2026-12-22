package io.github.fncreborn.android;

import android.app.ActivityManager;
import android.app.ApplicationExitInfo;
import android.content.Context;
import android.os.Build;

import java.io.File;
import java.io.FileInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.nio.charset.StandardCharsets;
import java.util.Date;
import java.util.List;
import java.util.zip.ZipEntry;
import java.util.zip.ZipOutputStream;

/**
 * "Export logs": one zip with the logs and settings of the recent runs, why the
 * app last stopped, and the system's messages about it. Only the text files
 * named here go in: never game files, saves or recorded audio.
 */
final class LogExporter {
    private LogExporter() {}

    static String fileName() {
        String model = Build.MODEL.replaceAll("[^A-Za-z0-9]+", "-");
        return "Fisticuffs-logs_" + model + "_" + RunArchive.stamp(new Date()) + ".zip";
    }

    /** after: leaves out the runs up to and including this one; null for none. */
    static void export(Context context, String appInfo, OutputStream destination, String after)
            throws IOException {
        try (ZipOutputStream zip = new ZipOutputStream(destination)) {
            text(zip, "report.txt", report(context, appInfo));
            if (RunArchive.sessions(context).isFile()) {
                file(zip, "sessions.txt", RunArchive.sessions(context));
            }
            List<File> runs = RunArchive.runs(context);
            for (File run : runs) {
                if (after != null && run.getName().compareTo(after) <= 0) {
                    continue;
                }
                File[] files = run.listFiles((dir, name) ->
                        name.endsWith(".log") || name.equals("run.txt"));
                if (files == null) {
                    continue;
                }
                for (File file : files) {
                    file(zip, "runs/" + run.getName() + "/" + file.getName(), file);
                }
            }
            // The newest run's log is only moved to its folder at the next start.
            for (File log : RunArchive.currentLogs(context)) {
                file(zip, "latest/" + log.getName(), log);
            }
            text(zip, "logcat.txt", logcat());
        }
    }

    private static String report(Context context, String appInfo) {
        List<File> runs = RunArchive.runs(context);
        StringBuilder text = new StringBuilder(appInfo).append('\n')
                .append("Exported: ").append(RunArchive.stamp(new Date())).append('\n')
                .append("latest/ is the log of run ")
                .append(runs.isEmpty() ? "?" : runs.get(runs.size() - 1).getName()).append('\n')
                .append("Settings now: ").append(RunArchive.changedSettings(context)).append(" | ")
                .append(RunArchive.launcherSettings(context)).append('\n')
                .append("Game installed: ").append(Storage.isGameInstalled(context)).append('\n')
                .append("Game pack: build ").append(GamePack.build(context)).append(", ")
                .append(GamePack.state(context)).append('\n')
                .append("\nHow the app last stopped (newest first):\n");
        try {
            ActivityManager manager = context.getSystemService(ActivityManager.class);
            for (ApplicationExitInfo exit : manager.getHistoricalProcessExitReasons(null, 0, 12)) {
                text.append(RunArchive.stamp(new Date(exit.getTimestamp())))
                        .append("  ").append(reason(exit.getReason()))
                        .append(", status ").append(exit.getStatus())
                        .append(", memory ").append(exit.getRss() >> 10).append(" MB");
                if (exit.getDescription() != null) {
                    text.append(", ").append(exit.getDescription());
                }
                text.append('\n');
            }
        } catch (RuntimeException e) {
            text.append("not available: ").append(e).append('\n');
        }
        return text.toString();
    }

    private static String reason(int reason) {
        switch (reason) {
            case ApplicationExitInfo.REASON_EXIT_SELF: return "closed itself";
            case ApplicationExitInfo.REASON_SIGNALED: return "killed by a signal";
            case ApplicationExitInfo.REASON_LOW_MEMORY: return "killed: low memory";
            case ApplicationExitInfo.REASON_CRASH: return "crash (Java)";
            case ApplicationExitInfo.REASON_CRASH_NATIVE: return "crash (native)";
            case ApplicationExitInfo.REASON_ANR: return "not responding";
            case ApplicationExitInfo.REASON_USER_REQUESTED: return "closed by the user";
            default: return "reason " + reason;
        }
    }

    /** This app's own recent messages: Android gives an app no others. */
    private static String logcat() {
        try {
            Process process = new ProcessBuilder("logcat", "-d", "-v", "threadtime", "-t", "8000")
                    .redirectErrorStream(true).start();
            try (InputStream in = process.getInputStream()) {
                return new String(in.readAllBytes(), StandardCharsets.UTF_8);
            }
        } catch (IOException e) {
            return "logcat unavailable: " + e;
        }
    }

    private static void file(ZipOutputStream zip, String name, File file) throws IOException {
        zip.putNextEntry(new ZipEntry(name));
        try (InputStream in = new FileInputStream(file)) {
            in.transferTo(zip);
        }
        zip.closeEntry();
    }

    private static void text(ZipOutputStream zip, String name, String text) throws IOException {
        zip.putNextEntry(new ZipEntry(name));
        zip.write(text.getBytes(StandardCharsets.UTF_8));
        zip.closeEntry();
    }
}

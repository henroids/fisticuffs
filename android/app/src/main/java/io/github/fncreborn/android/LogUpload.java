package io.github.fncreborn.android;

import android.content.Context;
import android.content.SharedPreferences;
import android.util.Base64;

import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.IOException;
import java.io.OutputStream;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.util.List;

import javax.net.ssl.HttpsURLConnection;

/**
 * Sends the logs to the owner's private repository on GitHub. Off until he
 * pastes a fine-grained key that can write to that repository only; the key
 * stays in the app's private storage. What is sent is what "Export logs" saves.
 */
final class LogUpload {
    static final String REPO = "henroids/fisticuffs-logs";
    /** A log written to more recently than this may be of a game still running. */
    static final long SETTLED_MS = 20_000;

    private LogUpload() {}

    private static SharedPreferences prefs(Context context) {
        return context.getSharedPreferences("log_upload", Context.MODE_PRIVATE);
    }

    static boolean on(Context context) {
        return !prefs(context).getString("key", "").isEmpty();
    }

    /** Sets the key; an empty one turns sending off. */
    static void setKey(Context context, String key) {
        prefs(context).edit().putString("key", key).remove("sent").apply();
    }

    /** The newest run and how long its log is; changes when there is something new to send. */
    private static String newest(Context context) {
        List<File> runs = RunArchive.runs(context);
        long length = 0;
        for (File log : RunArchive.currentLogs(context)) {
            length += log.length();
        }
        return (runs.isEmpty() ? "" : runs.get(runs.size() - 1).getName()) + "|" + length;
    }

    static boolean pending(Context context) {
        return on(context) && !RunArchive.runs(context).isEmpty()
                && !newest(context).equals(prefs(context).getString("sent", ""));
    }

    static boolean settled(Context context) {
        for (File log : RunArchive.currentLogs(context)) {
            if (System.currentTimeMillis() - log.lastModified() < SETTLED_MS) {
                return false;
            }
        }
        return true;
    }

    /** Sends the runs that were not sent yet, or all of them. Not for the main thread. */
    static void send(Context context, String appInfo, boolean everything) throws IOException {
        String sent = prefs(context).getString("sent", ""), newest = newest(context);
        // A run sent while it was the newest is complete unless its log grew since;
        // then it is still the newest, whose log always goes along.
        String after = everything || sent.isEmpty() ? null : sent.substring(0, sent.indexOf('|'));
        ByteArrayOutputStream zip = new ByteArrayOutputStream();
        LogExporter.export(context, appInfo, zip, after);
        String name = LogExporter.fileName();
        byte[] body = ("{\"message\":\"" + name + "\",\"content\":\""
                + Base64.encodeToString(zip.toByteArray(), Base64.NO_WRAP) + "\"}")
                .getBytes(StandardCharsets.UTF_8);
        HttpsURLConnection http = (HttpsURLConnection) new URL("https://api.github.com/repos/"
                + REPO + "/contents/logs/" + name).openConnection();
        try {
            http.setRequestMethod("PUT");
            http.setConnectTimeout(15_000);
            http.setReadTimeout(60_000);
            http.setRequestProperty("Authorization",
                    "Bearer " + prefs(context).getString("key", ""));
            http.setRequestProperty("Accept", "application/vnd.github+json");
            http.setRequestProperty("Content-Type", "application/json");
            http.setDoOutput(true);
            http.setFixedLengthStreamingMode(body.length);
            try (OutputStream out = http.getOutputStream()) {
                out.write(body);
            }
            int code = http.getResponseCode();
            if (code == 401) {
                throw new IOException("GitHub refused the key. It may have expired.");
            } else if (code == 403 || code == 404) {
                throw new IOException("the key cannot write to " + REPO + ".");
            } else if (code != 200 && code != 201) {
                throw new IOException("GitHub answered " + code + ".");
            }
        } finally {
            http.disconnect();
        }
        prefs(context).edit().putString("sent", newest).apply();
    }
}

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
 * Sends the logs to the owner's PC when its window is open on the same Wi-Fi
 * (PcShare), and otherwise to his private repository on GitHub if he pasted a
 * fine-grained key that can write to that repository only; the key stays in the
 * app's private storage. Off until he turns it on, and then only when he presses
 * "Send logs": nothing is sent by itself.
 */
final class LogUpload {
    static final String REPO = "henroids/fisticuffs-logs";

    private LogUpload() {}

    private static SharedPreferences prefs(Context context) {
        return context.getSharedPreferences("log_upload", Context.MODE_PRIVATE);
    }

    static boolean on(Context context) {
        return prefs(context).getBoolean("on", hasKey(context));
    }

    static boolean hasKey(Context context) {
        return !prefs(context).getString("key", "").isEmpty();
    }

    /** Turns sending on or off; without a key only the PC gets logs. */
    static void set(Context context, boolean on, String key) {
        prefs(context).edit().putBoolean("on", on).putString("key", key).remove("sent").apply();
    }

    /** Sends the newest run and all that were not sent yet. Not for the main thread. */
    static void send(Context context, String appInfo) throws IOException {
        List<File> runs = RunArchive.runs(context);
        String newest = runs.isEmpty() ? "" : runs.get(runs.size() - 1).getName();
        // Up to build 60 the length of the log followed the name.
        String sent = prefs(context).getString("sent", "").split("\\|")[0];
        // The newest run's log always goes along, so a run that was sent is complete.
        String after = sent.isEmpty() ? null : sent;
        ByteArrayOutputStream zip = new ByteArrayOutputStream();
        LogExporter.export(context, appInfo, zip, after);
        String name = LogExporter.fileName();
        PcShare pc = PcShare.find();
        if (pc != null) {
            pc.sendLog(name, zip.toByteArray());
        } else if (hasKey(context)) {
            sendToGitHub(context, name, zip.toByteArray());
        } else {
            throw new IOException("the App updates window on your PC isn't open, "
                    + "or the PC isn't on this Wi-Fi.");
        }
        prefs(context).edit().putString("sent", newest).apply();
    }

    private static void sendToGitHub(Context context, String name, byte[] zip) throws IOException {
        byte[] body = ("{\"message\":\"" + name + "\",\"content\":\""
                + Base64.encodeToString(zip, Base64.NO_WRAP) + "\"}")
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
    }
}

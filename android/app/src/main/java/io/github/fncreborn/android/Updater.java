package io.github.fncreborn.android;

import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.content.pm.PackageInstaller;

import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.util.function.Consumer;
import java.util.function.IntConsumer;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

import javax.net.ssl.HttpsURLConnection;

/**
 * Updates the app from the owner's PC when it shares one on the same Wi-Fi, and
 * otherwise from this repository's GitHub releases, which
 * .github/workflows/release-app.yml makes: tag f&lt;build&gt;, one APK without any
 * game code. Android itself refuses an APK signed with another key.
 */
final class Updater {
    private static final String RELEASES =
            "https://api.github.com/repos/henroids/fisticuffs/releases?per_page=20";
    private static final String DOWNLOADS =
            "https://github.com/henroids/fisticuffs/releases/download/";
    private static final Pattern TAG = Pattern.compile("f(\\d{1,6})");
    private static final Pattern PACK_ABI = Pattern.compile("<!-- pack-abi: ([0-9a-f]+) -->");
    private static final long MAX_BYTES = 512L << 20;

    private Updater() {}

    static final class Release {
        int build;
        String notes;
        /** The game pack it needs, "" when the release does not say. */
        String packAbi;
        private PcShare pc;
        private String url;
        private String sha256;
        private long size;
    }

    /** The newest release above this app's build, or null. Not for the main thread. */
    static Release check() throws IOException {
        PcShare pc = PcShare.find();
        JSONObject shared;
        try {
            shared = new JSONObject(pc != null ? pc.answer : "{}");
        } catch (JSONException e) {
            throw new IOException("The PC's answer could not be read.", e);
        }
        if (!shared.has("build")) {
            try {
                return checkGitHub();
            } catch (IOException e) {
                throw new IOException("No PC on this Wi-Fi shares an update, and GitHub can't be used ("
                        + e.getMessage() + ")", e);
            }
        }
        try {
            Release release = new Release();
            release.build = shared.getInt("build");
            release.notes = shared.getString("notes");
            release.packAbi = shared.getString("abi");
            release.sha256 = shared.getString("sha256");
            release.size = shared.getLong("size");
            release.pc = pc;
            return release.build > BuildConfig.BUILD ? release : null;
        } catch (JSONException e) {
            throw new IOException("The PC's answer could not be read.", e);
        }
    }

    private static Release checkGitHub() throws IOException {
        HttpsURLConnection http = open(RELEASES);
        String json;
        try (InputStream in = http.getInputStream()) {
            json = new String(in.readAllBytes(), StandardCharsets.UTF_8);
        } finally {
            http.disconnect();
        }
        try {
            return newest(json, BuildConfig.BUILD);
        } catch (JSONException e) {
            throw new IOException("GitHub's answer could not be read.");
        }
    }

    static Release newest(String json, int current) throws JSONException {
        Release best = null;
        JSONArray releases = new JSONArray(json);
        for (int i = 0; i < releases.length(); i++) {
            JSONObject entry = releases.getJSONObject(i);
            Matcher tag = TAG.matcher(entry.optString("tag_name"));
            if (entry.optBoolean("draft") || !tag.matches()) {
                continue;
            }
            int build = Integer.parseInt(tag.group(1));
            if (build <= (best != null ? best.build : current)) {
                continue;
            }
            JSONArray assets = entry.getJSONArray("assets");
            for (int j = 0; j < assets.length(); j++) {
                JSONObject asset = assets.getJSONObject(j);
                String url = asset.optString("browser_download_url");
                String digest = asset.optString("digest");
                if (!url.startsWith(DOWNLOADS) || !url.endsWith(".apk")
                        || !digest.startsWith("sha256:")) {
                    continue;
                }
                String body = entry.optString("body");
                Matcher abi = PACK_ABI.matcher(body);
                best = new Release();
                best.build = build;
                best.packAbi = abi.find() ? abi.group(1) : "";
                best.notes = body.replaceAll("(?s)<!--.*?-->", "").trim();
                best.url = url;
                best.sha256 = digest.substring("sha256:".length());
                best.size = asset.optLong("size");
                break;
            }
        }
        return best;
    }

    /** Downloads and checks the APK. Not for the main thread. */
    static File download(Context context, Release release, IntConsumer percent) throws IOException {
        File folder = new File(context.getCacheDir(), "update");
        File[] old = folder.listFiles();
        if (old != null) {
            for (File file : old) {
                file.delete();
            }
        }
        if (!folder.isDirectory() && !folder.mkdirs()) {
            throw new IOException("Could not create " + folder + ".");
        }
        if (release.size <= 0 || release.size > MAX_BYTES) {
            throw new IOException("The update has an unexpected size.");
        }
        MessageDigest digest;
        try {
            digest = MessageDigest.getInstance("SHA-256");
        } catch (NoSuchAlgorithmException e) {
            throw new IOException(e);
        }
        File apk = new File(folder, "Fisticuffs-" + release.build + ".apk");
        try (InputStream in = release.pc != null ? release.pc.open()
                        : open(release.url).getInputStream();
                OutputStream out = new FileOutputStream(apk)) {
            byte[] buffer = new byte[1 << 16];
            long done = 0;
            int shown = -1;
            for (int count; (count = in.read(buffer)) > 0; ) {
                done += count;
                if (done > release.size) {
                    break;
                }
                out.write(buffer, 0, count);
                digest.update(buffer, 0, count);
                int now = (int) (done * 100 / release.size);
                if (now != shown) {
                    shown = now;
                    percent.accept(now);
                }
            }
        }
        StringBuilder sum = new StringBuilder();
        for (byte value : digest.digest()) {
            sum.append(String.format("%02x", value));
        }
        if (!sum.toString().equals(release.sha256)) {
            apk.delete();
            throw new IOException("The download was damaged. Try again.");
        }
        return apk;
    }

    /**
     * Hands the APK to Android, which replaces the app and closes it. Android may
     * ask first; failed gets the reason if nothing was installed.
     */
    static void install(Context context, File apk, Consumer<String> failed) throws IOException {
        Context app = context.getApplicationContext();
        PackageInstaller installer = app.getPackageManager().getPackageInstaller();
        PackageInstaller.SessionParams params = new PackageInstaller.SessionParams(
                PackageInstaller.SessionParams.MODE_FULL_INSTALL);
        params.setAppPackageName(app.getPackageName());
        params.setSize(apk.length());
        // After the first update made this way Android needs no second question.
        params.setRequireUserAction(PackageInstaller.SessionParams.USER_ACTION_NOT_REQUIRED);
        int id = installer.createSession(params);
        String action = app.getPackageName() + ".UPDATE_STATUS";
        BroadcastReceiver receiver = new BroadcastReceiver() {
            @Override
            public void onReceive(Context unused, Intent status) {
                if (status.getIntExtra(PackageInstaller.EXTRA_SESSION_ID, -1) != id) {
                    return;
                }
                int code = status.getIntExtra(PackageInstaller.EXTRA_STATUS,
                        PackageInstaller.STATUS_FAILURE);
                if (code == PackageInstaller.STATUS_PENDING_USER_ACTION) {
                    Intent confirm = status.getParcelableExtra(Intent.EXTRA_INTENT, Intent.class);
                    if (confirm != null) {
                        app.startActivity(confirm.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
                    }
                    return;
                }
                app.unregisterReceiver(this);
                if (code == PackageInstaller.STATUS_FAILURE_ABORTED) {
                    failed.accept("The update was not installed.");
                } else if (code != PackageInstaller.STATUS_SUCCESS) {
                    failed.accept("The update could not be installed: "
                            + status.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE));
                }
            }
        };
        try (PackageInstaller.Session session = installer.openSession(id)) {
            try (InputStream in = new FileInputStream(apk);
                    OutputStream out = session.openWrite("app", 0, apk.length())) {
                in.transferTo(out);
                session.fsync(out);
            }
            app.registerReceiver(receiver, new IntentFilter(action), Context.RECEIVER_NOT_EXPORTED);
            // Mutable: Android adds the status to it.
            session.commit(PendingIntent.getBroadcast(app, id,
                    new Intent(action).setPackage(app.getPackageName()),
                    PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_MUTABLE)
                    .getIntentSender());
        } catch (IOException | RuntimeException e) {
            try {
                installer.abandonSession(id);
            } catch (RuntimeException ignored) {
                // Already gone.
            }
            throw e;
        }
    }

    private static HttpsURLConnection open(String url) throws IOException {
        HttpsURLConnection http = (HttpsURLConnection) new URL(url).openConnection();
        http.setConnectTimeout(10_000);
        http.setReadTimeout(30_000);
        http.setUseCaches(false);
        http.setRequestProperty("User-Agent", "Fisticuffs");
        int code = http.getResponseCode();
        if (code != 200) {
            http.disconnect();
            throw new IOException("GitHub answered " + code + ".");
        }
        return http;
    }
}

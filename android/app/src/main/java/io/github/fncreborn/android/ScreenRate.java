package io.github.fncreborn.android;

import android.app.Activity;
import android.hardware.display.DisplayManager;
import android.os.Handler;
import android.os.Looper;
import android.provider.Settings;
import android.util.Log;
import android.view.Display;
import android.view.Surface;
import android.view.SurfaceHolder;
import android.view.WindowManager;

import java.io.File;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.StandardOpenOption;
import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Date;
import java.util.List;
import java.util.Locale;

/**
 * Asks Android for the refresh rate that suits the game while its window is in front: 60 Hz for
 * the usual 30 FPS. A screen that refreshes faster shows nothing new, and at 120 Hz the Retroid
 * Pocket Duo had no power left for the game's sound. There are two ways to ask. The window's
 * comes first; with 120 Hz set in Android the Duo stayed there, so if nothing has changed after
 * two seconds, the game's surface asks instead. The rate the screen really has goes to screen.log
 * in the run's folder, at the start and whenever it changes.
 */
final class ScreenRate implements DisplayManager.DisplayListener, SurfaceHolder.Callback {
    private static final long CHECK_AFTER_MS = 2000;

    private final Activity activity;
    private final SurfaceHolder holder;
    private final DisplayManager manager;
    private final Handler handler = new Handler(Looper.getMainLooper());
    private final Display.Mode best;
    private boolean surfaceAsks;
    private String written;

    /** holder: of the surface the game draws to. */
    ScreenRate(Activity activity, SurfaceHolder holder) {
        this.activity = activity;
        this.holder = holder;
        manager = activity.getSystemService(DisplayManager.class);
        int wanted = wanted(Math.max(1, GameSettings.get(activity, GameSettings.FRAME_RATE, 30)),
                FrameGeneration.hasDll(activity)
                        ? GameSettings.get(activity, GameSettings.FRAME_GENERATION, 0) : 0);
        List<String> rates = new ArrayList<>();
        Display.Mode now = activity.getDisplay().getMode();
        Display.Mode found = null;
        for (Display.Mode mode : activity.getDisplay().getSupportedModes()) {
            if (mode.getPhysicalWidth() != now.getPhysicalWidth()
                    || mode.getPhysicalHeight() != now.getPhysicalHeight()) {
                continue;
            }
            rates.add(hz(mode));
            // Screens have 59.94 or 60.0001 Hz, too.
            if (Math.abs(mode.getRefreshRate() - wanted) < 1) {
                found = mode;
            }
        }
        best = found;
        setWindowMode(best != null ? best.getModeId() : 0);
        write("The screen can do " + String.join(", ", rates) + " Hz, Android's settings say "
                + setting("min_refresh_rate") + " to " + setting("peak_refresh_rate")
                + ". Asked for: " + (best != null ? hz(best) + " Hz" : "nothing"));
    }

    private void setWindowMode(int id) {
        WindowManager.LayoutParams params = activity.getWindow().getAttributes();
        params.preferredDisplayModeId = id;
        activity.getWindow().setAttributes(params);
    }

    private String setting(String name) {
        try {
            String value = Settings.System.getString(activity.getContentResolver(), name);
            return value != null ? value : "-";
        } catch (SecurityException | IllegalArgumentException e) {
            return "?";
        }
    }

    private void askWithSurface() {
        Surface surface = holder.getSurface();
        if (surfaceAsks && surface != null && surface.isValid()) {
            surface.setFrameRate(best.getRefreshRate(), Surface.FRAME_RATE_COMPATIBILITY_DEFAULT,
                    Surface.CHANGE_FRAME_RATE_ALWAYS);
        }
    }

    private void check() {
        String rate = hz(activity.getDisplay().getMode());
        if (rate.equals(hz(best))) {
            return;
        }
        if (surfaceAsks) {
            write("Android keeps " + rate + " Hz");
            return;
        }
        surfaceAsks = true;
        // The window's wish would go before the surface's.
        setWindowMode(0);
        askWithSurface();
        write("Still " + rate + " Hz, so the game's surface asks for " + hz(best));
        handler.postDelayed(this::check, CHECK_AFTER_MS);
    }

    /**
     * The lowest usual rate that shows every frame equally long, or 0 to leave it to Android.
     * With frame generation the presenter shows one frame per refresh, so it has to be exactly
     * the generated rate.
     */
    static int wanted(int gameFps, int generated) {
        if (generated > 0) {
            return gameFps * (generated + 1);
        }
        return 60 % gameFps == 0 ? 60 : 120 % gameFps == 0 ? 120 : 0;
    }

    void start() {
        manager.registerDisplayListener(this, handler);
        onDisplayChanged(activity.getDisplay().getDisplayId());
        if (best != null) {
            holder.addCallback(this);
            handler.postDelayed(this::check, CHECK_AFTER_MS);
        }
    }

    void stop() {
        manager.unregisterDisplayListener(this);
        holder.removeCallback(this);
        handler.removeCallbacksAndMessages(null);
    }

    // Each time the game comes back to the front, its surface is a new one.
    @Override
    public void surfaceCreated(SurfaceHolder holder) {
        askWithSurface();
    }

    @Override
    public void surfaceChanged(SurfaceHolder holder, int format, int width, int height) {}

    @Override
    public void surfaceDestroyed(SurfaceHolder holder) {}

    @Override
    public void onDisplayChanged(int id) {
        Display display = activity.getDisplay();
        if (display == null || display.getDisplayId() != id) {
            return;
        }
        String rate = hz(display.getMode());
        if (!rate.equals(written)) {
            written = rate;
            write("Now " + rate + " Hz");
        }
    }

    @Override
    public void onDisplayAdded(int id) {}

    @Override
    public void onDisplayRemoved(int id) {}

    private static String hz(Display.Mode mode) {
        return String.format(Locale.ROOT, "%.0f", mode.getRefreshRate());
    }

    private void write(String text) {
        Log.i("FNCReborn", "[FNC-SCREEN] " + text);
        List<File> runs = RunArchive.runs(activity);
        if (runs.isEmpty()) {
            return;
        }
        String line = new SimpleDateFormat("yyyy-MM-dd HH:mm:ss", Locale.ROOT).format(new Date())
                + " [FNC-SCREEN] " + text + "\n";
        try {
            Files.write(new File(runs.get(runs.size() - 1), "screen.log").toPath(),
                    line.getBytes(StandardCharsets.UTF_8), StandardOpenOption.CREATE,
                    StandardOpenOption.APPEND);
        } catch (IOException e) {
            Log.w("FNCReborn", "Could not write screen.log", e);
        }
    }
}

// Modified for Fisticuffs (see NOTICE).
package io.github.fncreborn.android;

import android.app.Dialog;
import android.content.Context;
import android.content.Intent;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.os.Process;
import android.os.SystemClock;
import android.system.ErrnoException;
import android.system.Os;
import android.util.Log;
import android.view.Gravity;
import android.view.InputDevice;
import android.view.KeyEvent;
import android.view.MotionEvent;
import android.view.View;
import android.view.Window;
import android.view.WindowInsets;
import android.view.WindowInsetsController;
import android.widget.Button;
import android.widget.FrameLayout;
import android.widget.LinearLayout;

import org.libsdl.app.SDLActivity;

import java.io.File;

/** Runs the game: SDL's activity with this port's native libraries. */
public class GameActivity extends SDLActivity {
    private static final long FPS_INTERVAL_MS = 500;
    private static final long TOUCH_ATTACH_RETRY_MS = 250;

    /** Frames the game has presented so far, or -1 before its renderer is up (libmain.so). */
    private static native long nativeSwapCount();

    /** Stops the game while it can't be seen (librexruntime.so, clock.cpp). */
    private static native void nativeSetPaused(boolean paused);

    /** Which of SAVINGS is on (librexruntime.so, clock.cpp). */
    private static native void nativeSetSaving(int saving);

    /** Writes the profile in recording builds (FNC_PGO=generate); a no-op otherwise. */
    private static native void nativeWriteProfile();

    /** Connects the touch controls' virtual pad; false until the game's input is up. */
    private static native boolean nativeTouchPadAttach();

    /** Sets the virtual pad: buttons in SDL_GamepadButton order, sticks -1 to 1. */
    private static native void nativeTouchPadSet(int buttons, float leftX, float leftY,
            float rightX, float rightY, float leftTrigger, float rightTrigger);

    /** Touch controls setting: shown when no controller is connected, always, or never. */
    static final String TOUCH_AUTO = "auto", TOUCH_ON = "on", TOUCH_OFF = "off";

    private final Handler handler = new Handler(Looper.getMainLooper());
    private FramePerformance framePerformance;
    private ScreenRate screenRate;
    private Ui.Stats fpsView;
    private DeviceStats deviceStats;
    private long fpsLastCount = -1;
    private long fpsLastTime;
    private TouchControls touchControls;
    private boolean selectHeld;
    private boolean startHeld;
    private Dialog quitDialog;

    // The processor test: two ways to save work, to be compared in the same fight. Each
    // start of the game begins with "Off".
    private static final String[] SAVINGS = {"Off", "A", "B", "A + B"};
    private int saving;

    // Frame rate counter: off, the frame rate, or the frame rate with CPU and
    // GPU load and temperatures.
    static final int FPS_OFF = 0;
    static final int FPS_ONLY = 1;
    static final int FPS_STATS = 2;

    static int fpsCounter(Context context) {
        android.content.SharedPreferences prefs =
                context.getSharedPreferences("ui", Context.MODE_PRIVATE);
        // Earlier versions only had an on/off switch.
        return prefs.getInt("fps_counter", prefs.getBoolean("show_fps", false) ? FPS_ONLY : FPS_OFF);
    }

    static void setFpsCounter(Context context, int mode) {
        context.getSharedPreferences("ui", Context.MODE_PRIVATE).edit()
                .putInt("fps_counter", mode).apply();
    }

    /** SDL's Android audio driver: "" for SDL's choice (AAudio) or "openslES". */
    static String audioDriver(Context context) {
        return context.getSharedPreferences("ui", Context.MODE_PRIVATE).getString("audio_driver", "");
    }

    static void setAudioDriver(Context context, String driver) {
        context.getSharedPreferences("ui", Context.MODE_PRIVATE).edit()
                .putString("audio_driver", driver).apply();
    }

    static String touchControls(Context context) {
        return context.getSharedPreferences("ui", Context.MODE_PRIVATE)
                .getString("touch_controls", TOUCH_AUTO);
    }

    static void setTouchControls(Context context, String mode) {
        context.getSharedPreferences("ui", Context.MODE_PRIVATE).edit()
                .putString("touch_controls", mode).apply();
    }

    /** Whether a press on the touch controls gives a short vibration. */
    static boolean touchVibration(Context context) {
        return context.getSharedPreferences("ui", Context.MODE_PRIVATE)
                .getBoolean("touch_vibration", true);
    }

    static void setTouchVibration(Context context, boolean on) {
        context.getSharedPreferences("ui", Context.MODE_PRIVATE).edit()
                .putBoolean("touch_vibration", on).apply();
    }

    /** Whether a physical controller (built in or connected) is present. */
    static boolean controllerConnected() {
        for (int id : InputDevice.getDeviceIds()) {
            InputDevice device = InputDevice.getDevice(id);
            if (device != null && !device.isVirtual()
                    && (device.getSources() & InputDevice.SOURCE_GAMEPAD)
                            == InputDevice.SOURCE_GAMEPAD) {
                return true;
            }
        }
        return false;
    }

    private static void setOrUnset(String name, String value) throws ErrnoException {
        if (value.isEmpty()) {
            Os.unsetenv(name);
        } else {
            Os.setenv(name, value, true);
        }
    }

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        // The native side reads FNC_HOME to find the game files, saves and
        // settings; it has to be set before SDL starts the game's thread.
        try {
            Os.setenv("FNC_HOME", Storage.home(this).getAbsolutePath(), true);
            Os.setenv("FNC_GAME", Storage.gameFolder(this).getAbsolutePath(), true);
            // The player's own Lossless.dll for frame generation (lsfg-vk).
            if (FrameGeneration.hasDll(this)) {
                Os.setenv("LSFG_DLL_PATH_UNIX", FrameGeneration.dll(this).getAbsolutePath(), true);
            } else {
                Os.unsetenv("LSFG_DLL_PATH_UNIX");
            }
            // Written as the first [FNC-APP] line of FNCReborn.log.
            Os.setenv("FNC_APP_INFO", appInfo(this), true);
            // A custom Vulkan driver installed from the launcher: the runtime
            // hands these to libadrenotools when it opens Vulkan.
            File driver = GpuDriver.library(this);
            setOrUnset("REX_VULKAN_DRIVER_DIR", driver != null ? driver.getParent() + "/" : "");
            setOrUnset("REX_VULKAN_DRIVER_NAME", driver != null ? driver.getName() : "");
            if (driver != null) {
                Os.setenv("REX_VULKAN_DRIVER_HOOK_DIR",
                        getApplicationInfo().nativeLibraryDir + "/", true);
                Os.setenv("REX_VULKAN_DRIVER_TMP_DIR", getCodeCacheDir().getAbsolutePath() + "/",
                        true);
            }
            // SDL reads its audio driver from the environment when the game
            // opens audio. Unset, it picks AAudio.
            String audio = audioDriver(this);
            setOrUnset("SDL_AUDIO_DRIVER", audio);
            // Mesa drivers (Turnip, PanVK) keep compiled shaders on disk only
            // when given a folder: Android has no default one for them. The
            // system drivers ignore these.
            File shaderCache = GpuDriver.shaderCache(this);
            Os.setenv("MESA_SHADER_CACHE_DIR", shaderCache.getAbsolutePath(), true);
            Os.setenv("MESA_SHADER_CACHE_MAX_SIZE", "512M", true);
            setOrUnset("TU_DEBUG", GpuDriver.turnipMode(this));
            setOrUnset("IR3_SHADER_DEBUG", GpuDriver.shaderDebug(this));
        } catch (ErrnoException e) {
            Log.e("FNCReborn", "Could not pass settings to the game", e);
        }
        // Before the game opens its log.
        RunArchive.startRun(this, appInfo(this));
        super.onCreate(savedInstanceState);
        if (mSurface != null) {  // Null when SDL could not load the game's libraries.
            screenRate = new ScreenRate(this, mSurface.getHolder());
        }
        framePerformance = FramePerformance.create(this,
                GameSettings.get(this, GameSettings.FRAME_RATE, 30), GameActivity::swapCount);
        String touch = touchControls(this);
        if (touch.equals(TOUCH_ON) || (touch.equals(TOUCH_AUTO) && !controllerConnected())) {
            addTouchControls();
        }
        if (fpsCounter(this) != FPS_OFF) {
            if (fpsCounter(this) == FPS_STATS) {
                deviceStats = new DeviceStats(this);
            }
            addFpsView();
        }
    }

    private void addTouchControls() {
        touchControls = new TouchControls(this, touchVibration(this), (buttons, leftX, leftY, rightX, rightY,
                leftTrigger, rightTrigger) -> {
            try {
                nativeTouchPadSet(buttons, leftX, leftY, rightX, rightY, leftTrigger,
                        rightTrigger);
            } catch (UnsatisfiedLinkError e) {
                // The game library is not loaded yet.
            }
        });
        addContentView(touchControls, new FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT));
        handler.post(this::attachTouchPad);
    }

    // The virtual pad can only be connected once the game has started SDL's
    // gamepad support, a moment after the activity is up.
    private void attachTouchPad() {
        if (touchControls == null) {
            return;
        }
        boolean attached;
        try {
            attached = nativeTouchPadAttach();
        } catch (UnsatisfiedLinkError e) {
            attached = false;
        }
        if (!attached) {
            handler.postDelayed(this::attachTouchPad, TOUCH_ATTACH_RETRY_MS);
        }
    }

    // In Auto mode the overlay steps aside once a controller is used. The pad
    // stays connected and idle, so the game does not see a disconnect.
    private void hideTouchControlsForController(InputDevice device) {
        if (touchControls == null || touchControls.getVisibility() != View.VISIBLE
                || device == null || device.isVirtual()
                || (device.getSources() & InputDevice.SOURCE_GAMEPAD)
                        != InputDevice.SOURCE_GAMEPAD
                || !touchControls(this).equals(TOUCH_AUTO)) {
            return;
        }
        touchControls.setVisibility(View.GONE);
        try {
            nativeTouchPadSet(0, 0, 0, 0, 0, 0, 0);
        } catch (UnsatisfiedLinkError e) {
            // Nothing to release.
        }
    }

    @Override
    public boolean dispatchKeyEvent(KeyEvent event) {
        hideTouchControlsForController(event.getDevice());
        int code = event.getKeyCode();
        boolean down = event.getAction() == KeyEvent.ACTION_DOWN;
        if (code == KeyEvent.KEYCODE_BACK) {
            if (down && event.getRepeatCount() == 0) {
                askToQuit();
            }
            return true;
        }
        if (code == KeyEvent.KEYCODE_BUTTON_SELECT) {
            selectHeld = down;
        } else if (code == KeyEvent.KEYCODE_BUTTON_START) {
            startHeld = down;
        }
        if (down && selectHeld && startHeld) {
            // The pop-up takes the releases, so the game gets them here; otherwise
            // it would think the first of the two buttons is still held.
            release(event, KeyEvent.KEYCODE_BUTTON_SELECT);
            release(event, KeyEvent.KEYCODE_BUTTON_START);
            selectHeld = startHeld = false;
            askToQuit();
            return true;
        }
        return super.dispatchKeyEvent(event);
    }

    private void release(KeyEvent pressed, int code) {
        super.dispatchKeyEvent(new KeyEvent(pressed.getDownTime(), pressed.getEventTime(),
                KeyEvent.ACTION_UP, code, 0, 0, pressed.getDeviceId(), 0, pressed.getFlags(),
                pressed.getSource()));
    }

    @Override
    public void onBackPressed() {
        askToQuit();
    }

    /** Back, or Select and Start together: stay in the game or go to the launcher. */
    private void askToQuit() {
        if (quitDialog != null && quitDialog.isShowing()) {
            return;
        }
        LinearLayout frame = new LinearLayout(this);
        frame.setGravity(Gravity.CENTER);
        LinearLayout column = new LinearLayout(this);
        column.setOrientation(LinearLayout.VERTICAL);
        frame.addView(column, new LinearLayout.LayoutParams(Ui.dp(this, 380),
                LinearLayout.LayoutParams.WRAP_CONTENT));
        LinearLayout panel = Ui.panel(this, column);
        panel.addView(Ui.title(this, "Quit to the menu?", 20));
        panel.addView(Ui.text(this, "The game closes. A fight in progress is lost.", 14, Ui.MUTED));
        quitDialog = new Dialog(this, android.R.style.Theme_Translucent_NoTitleBar);
        View stay = Ui.button(this, panel, "Keep playing", false, v -> quitDialog.dismiss());
        Ui.button(this, panel, savingLabel(), false, v -> {
            setSaving((saving + 1) % SAVINGS.length);
            ((Button) v).setText(savingLabel());
        });
        Ui.button(this, panel, "Quit to menu", false, v -> {
            quitDialog.dismiss();
            quitToLauncher();
        });
        frame.setBackgroundColor(0xAA000000);
        quitDialog.setContentView(frame);
        quitDialog.setOnDismissListener(dialog -> hideSystemBars(getWindow()));
        quitDialog.show();
        quitDialog.getWindow().setLayout(FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT);
        hideSystemBars(quitDialog.getWindow());
        stay.requestFocus();
    }

    private String savingLabel() {
        return "Processor test: " + SAVINGS[saving];
    }

    private void setSaving(int next) {
        try {
            nativeSetSaving(next);
        } catch (UnsatisfiedLinkError e) {
            return;  // The runtime is not loaded yet.
        }
        saving = next;
        if (fpsView != null) {
            fpsView.set("TEST", SAVINGS[saving]);
        }
    }

    private static void hideSystemBars(Window window) {
        WindowInsetsController bars = window.getInsetsController();
        if (bars != null) {
            bars.hide(WindowInsets.Type.systemBars());
            bars.setSystemBarsBehavior(
                    WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE);
        }
    }

    private void quitToLauncher() {
        // The launcher that is already open, not a second one on top of it.
        startActivity(new Intent(this, LauncherActivity.class).addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP
                        | Intent.FLAG_ACTIVITY_SINGLE_TOP));
        finish();
    }

    @Override
    public boolean dispatchGenericMotionEvent(MotionEvent event) {
        hideTouchControlsForController(event.getDevice());
        return super.dispatchGenericMotionEvent(event);
    }

    // A view of the app's window above the game's surface: the system puts it
    // on screen, the game's renderer never sees it.
    private void addFpsView() {
        fpsView = new Ui.Stats(this);
        FrameLayout.LayoutParams params = new FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.WRAP_CONTENT, FrameLayout.LayoutParams.WRAP_CONTENT,
                Gravity.TOP | Gravity.START);
        params.leftMargin = params.topMargin = Ui.dp(this, 6);
        addContentView(fpsView, params);
        handler.postDelayed(this::updateFps, FPS_INTERVAL_MS);
    }

    private void updateFps() {
        if (fpsView == null) {
            return;
        }
        long count;
        try {
            count = nativeSwapCount();
        } catch (UnsatisfiedLinkError e) {
            // The game library is not loaded (yet): try again later.
            count = -1;
        }
        long now = SystemClock.elapsedRealtime();
        if (count >= 0 && fpsLastCount >= 0 && now > fpsLastTime) {
            fpsView.set("FPS", String.valueOf(Math.round((count - fpsLastCount) * 1000.0
                    / (now - fpsLastTime))));
            if (deviceStats != null) {
                deviceStats.values().forEach(fpsView::set);
            }
        }
        fpsLastCount = count;
        fpsLastTime = now;
        handler.postDelayed(this::updateFps, FPS_INTERVAL_MS);
    }

    /** App version, device, chip, Android version, GPU and GPU driver, for the log. */
    static String appInfo(Context context) {
        String version;
        try {
            android.content.pm.PackageInfo info =
                    context.getPackageManager().getPackageInfo(context.getPackageName(), 0);
            version = info.versionName;
        } catch (android.content.pm.PackageManager.NameNotFoundException e) {
            version = "?";
        }
        String driver = GpuDriver.displayName(context);
        return "Fisticuffs " + version
                + " | " + Build.MANUFACTURER + " " + Build.MODEL
                + " | " + Build.SOC_MANUFACTURER + " " + Build.SOC_MODEL
                + " | Android " + Build.VERSION.RELEASE + " (API " + Build.VERSION.SDK_INT + ")"
                + " | GPU " + GpuInfo.name(context)
                + " | driver " + (driver != null ? driver : "system")
                + " | pack " + GamePack.build(context);
    }

    /** nativeSwapCount, or -1 while the game library is not loaded. */
    private static long swapCount() {
        try {
            return nativeSwapCount();
        } catch (UnsatisfiedLinkError e) {
            return -1;
        }
    }

    @Override
    protected void onResume() {
        super.onResume();
        if (framePerformance != null) {
            framePerformance.start();
        }
    }

    @Override
    protected void onPause() {
        if (framePerformance != null) {
            framePerformance.stop();
        }
        try {
            nativeWriteProfile();
        } catch (UnsatisfiedLinkError e) {
            // The game library is not loaded.
        }
        super.onPause();
    }

    private static void setPaused(boolean paused) {
        try {
            nativeSetPaused(paused);
        } catch (UnsatisfiedLinkError e) {
            // The runtime is not loaded.
        }
    }

    // Not in onPause: with two screens the game can be in view while another app has the focus.
    @Override
    protected void onStart() {
        super.onStart();
        setPaused(false);
        if (screenRate != null) {
            screenRate.start();
        }
    }

    @Override
    protected void onStop() {
        // Quitting needs the game's threads.
        setPaused(!isFinishing());
        if (screenRate != null) {
            screenRate.stop();
        }
        super.onStop();
    }

    @Override
    protected void onDestroy() {
        setPaused(false);
        if (framePerformance != null) {
            framePerformance.stop();
            framePerformance = null;
        }
        fpsView = null;
        touchControls = null;
        if (quitDialog != null) {
            quitDialog.dismiss();
        }
        handler.removeCallbacksAndMessages(null);
        // The game ends its process itself when it is told to quit (below). If it hangs
        // instead, it must not go on using the battery, and it cannot start twice in
        // one process. The launcher is in another one (AndroidManifest.xml).
        Thread end = new Thread(() -> {
            SystemClock.sleep(3000);
            Process.killProcess(Process.myPid());
        }, "EndProcess");
        end.setDaemon(true);
        end.start();
        super.onDestroy();
    }

    @Override
    protected String[] getLibraries() {
        // SDL is linked into the runtime library, which therefore also carries
        // the JNI entry points SDL's Java classes call.
        return new String[] {"c++_shared", "rexruntime"};
    }

    // The game's own code is not in the app: it comes from the game pack.
    @Override
    public void loadLibraries() {
        super.loadLibraries();
        System.load(getMainSharedObject());
    }

    @Override
    protected String getMainSharedObject() {
        return GamePack.library(this).getAbsolutePath();
    }
}

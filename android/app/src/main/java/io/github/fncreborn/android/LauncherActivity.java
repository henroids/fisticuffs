// Modified for Fisticuffs (see NOTICE).
package io.github.fncreborn.android;

import android.app.Activity;
import android.content.Intent;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.os.ParcelFileDescriptor;
import android.provider.Settings;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.ProgressBar;
import android.widget.TextView;

import java.io.File;
import java.io.FileInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.nio.channels.FileChannel;
import java.util.List;

/**
 * First screen: lets the user grant file access, install the game from their
 * own disc image and start it. Plain buttons, so a controller's D-pad and A
 * button work as well as touch.
 */
public class LauncherActivity extends Activity {
    private static final int REQUEST_PICK_ISO = 1;
    private static final int REQUEST_PICK_DRIVER = 2;
    private static final int REQUEST_PICK_LOSSLESS = 3;
    private static final int REQUEST_PICK_DLC = 4;
    private static final int REQUEST_SAVE_LOGS = 5;
    private static final int REQUEST_PICK_PACK = 6;
    // The launcher's pages.
    private static final int HOME = 0, SETTINGS = 1, ADVANCED = 2, DLC = 3;
    // The values the game accepts (see FNCReborn.toml).
    private static final int[] FRAME_RATES = {30, 40, 50, 60, 120};
    private static final int[] PUNCH_SOUNDS = {0, 1, 2};
    private static final String[][] PUNCH_SOUND_LABELS = {
        {"Original", "As the game mixes it"},
        {"Less boom", "A lighter thump"},
        {"Fleshy", "A lighter thump and more slap"},
    };
    // Frames generated between two game frames: off, 2x, 3x.
    private static final int[] FRAME_GENERATION_MODES = {0, 1, 2};
    // lsfg-vk flow scale in percent; 70 is the default.
    private static final int[] FRAME_GENERATION_FLOWS = {70, 100, 50};
    // How many frames the game may prepare ahead of the GPU. The first entry is
    // what the game uses when the setting is absent.
    private static final int[] QUEUED_FRAMES = {2, 1, 3};
    // GPU submission: 0 = normal; otherwise also every this many draws.
    private static final int[] SUBMIT_EVERY_DRAWS = {0, 128};
    // Seconds of game audio to save as audio_dump.wav, for reports of bad sound.
    private static final int[] AUDIO_DUMP_SECONDS = {0, 30};
    // Audio device buffer in sample frames at 48 kHz; the first is the default.
    private static final int[] AUDIO_BUFFERS = {512, 1024, 2048, 4096};
    // How the picture is scaled to the screen: present_effect and its label.
    private static final String[][] UPSCALERS = {
        {"fsr", "FSR 1 (sharp)"}, {"cas", "CAS (sharpening)"}, {"bilinear", "bilinear (soft)"},
    };

    private static final String[] READBACK_LABELS = {
        "fast", "careful", "full", "off",
    };
    private static final String[] READBACK_NOTES = {
        "Not tried here. Fighters and ropes are said to vanish for a moment",
        "Default",
        "Not tried here. Said to be the slowest",
        "For testing. Clothing and skin are said to break",
    };
    // Mesa Turnip only: TU_DEBUG value and label. Turnip normally decides per
    // render pass whether to render in tiles or straight to memory.
    private static final String[][] TURNIP_MODES = {
        {"", "automatic"}, {"sysmem", "direct (sysmem)"}, {"gmem", "tiled (gmem)"},
    };

    private final Handler handler = new Handler(Looper.getMainLooper());
    private TextView status;
    private Button accessButton;
    private Button installButton;
    private Button startButton;
    private Button cancelButton;
    private Ui.Row driverRow;
    private TextView versionButton;
    private TextView losslessStatus;
    private Button losslessRemoveButton;
    private Ui.Row frameGenerationButton;
    private Ui.Row frameGenerationModeButton;
    private Ui.Row frameGenerationFlowButton;
    private TextView dlcStatus;
    private Button dlcRemoveButton;
    private boolean dlcCopying;
    private TextView exportButton;
    private Button packButton;
    private Button updateButton;
    private Ui.Row updateRow;
    private Ui.Row packRow;
    private Ui.Row logsRow;
    // One check for updates each time the app is opened.
    private static boolean updateChecked;
    private static Updater.Release update;
    private boolean updating;
    private final Runnable sendNewLogs = this::sendNewLogs;
    private boolean exporting;
    private Ui.Row frameRateButton;
    private Ui.Row refereeButton;
    private Ui.Row punchSoundButton;
    private Ui.Row msaaButton;
    private Ui.Row occlusionButton;
    private Ui.Row shaderStorageButton;
    private Ui.Row boundAreaButton;
    private Ui.Row directCopiesButton;
    private Ui.Row sceneOnceButton;
    private Ui.Row queuedFramesButton;
    private Ui.Row submissionButton;
    private Ui.Row upscalerButton;
    private Ui.Row readbackButton;
    private Ui.Row profileButton;
    private Ui.Row fpsButton;
    private Ui.Row hintsButton;
    private Ui.Row touchButton;
    private Ui.Row touchVibrationButton;
    private Ui.Row audioDumpButton;
    private Ui.Row audioBufferButton;
    private Ui.Row audioDriverButton;
    private Ui.Row turnipButton;
    private Ui.Row driverTestButton;
    private Ui.Pages pages;
    private TextView notice;
    private View homeButton;
    private View settingsButton;
    private Ui.Cell frameRateCell;
    private Ui.Cell upscalerCell;
    private Ui.Cell driverCell;
    private Ui.Cell fpsCell;
    private Ui.Cell refereeCell;
    private Ui.Row dlcRow;
    private ProgressBar progress;
    private IsoInstaller installer;
    private String message = "";

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        useCarefulReadbackOnce();

        Ui.Page page = Ui.page(this, "Fisticuffs");
        // What just happened or went wrong; above the pages, so it shows on each.
        notice = Ui.card(this, page.column);
        updateButton = Ui.button(this, page.column, "", true, v -> installUpdate());
        ((LinearLayout.LayoutParams) updateButton.getLayoutParams()).setMargins(
                0, 0, 0, Ui.dp(this, 12));
        pages = new Ui.Pages(this, page, "Fisticuffs", "Settings", "Advanced", "DLC");
        homeButton = page.stripButton(this, "Back", v -> show(HOME));
        settingsButton = page.stripButton(this, "Settings", v -> show(SETTINGS));
        exportButton = page.stripButton(this, "Export logs", v -> {
            if (LogUpload.on(this)) {
                sendLogs(true);
            } else {
                exportLogs();
            }
        });
        LinearLayout home = pages.get(HOME);
        LinearLayout settings = pages.get(SETTINGS);
        LinearLayout advanced = pages.get(ADVANCED);
        LinearLayout dlc = pages.get(DLC);

        LinearLayout cells = Ui.cells(this, home);
        frameRateCell = new Ui.Cell(this, cells, "Frame rate",
                v -> cycle(GameSettings.FRAME_RATE, FRAME_RATES));
        upscalerCell = new Ui.Cell(this, cells, "Upscaling", v -> cycleUpscaler());
        driverCell = new Ui.Cell(this, cells, "Driver", v -> chooseDriver());
        fpsCell = new Ui.Cell(this, cells, "Show FPS", v -> cycleFpsCounter());
        refereeCell = new Ui.Cell(this, cells, "Referee",
                v -> toggleFlag(GameSettings.HIDE_REFEREE));

        LinearLayout card = Ui.panel(this, home);
        card.setOrientation(LinearLayout.HORIZONTAL);
        ImageView art = new ImageView(this);
        art.setImageResource(R.drawable.glove_pair);
        int artSize = Ui.dp(this, 168);
        card.addView(art, new LinearLayout.LayoutParams(artSize, artSize));
        LinearLayout main = new LinearLayout(this);
        main.setOrientation(LinearLayout.VERTICAL);
        main.setMinimumHeight(artSize);
        LinearLayout.LayoutParams mainParams = new LinearLayout.LayoutParams(
                0, ViewGroup.LayoutParams.WRAP_CONTENT, 1);
        mainParams.leftMargin = Ui.dp(this, 18);
        card.addView(main, mainParams);
        versionButton = Ui.titleWithButton(this, main, "Fight Night Champion",
                "Build " + BuildConfig.BUILD, v -> checkForUpdate(true));
        versionButton.setContentDescription(
                "Build " + BuildConfig.BUILD + ", check for updates");
        status = Ui.text(this, "", 14, Ui.MUTED);
        status.setLineSpacing(0, 1.15f);
        main.addView(status);
        progress = new ProgressBar(this, null, android.R.attr.progressBarStyleHorizontal);
        progress.setMax(1000);
        progress.setProgressTintList(android.content.res.ColorStateList.valueOf(Ui.MINT));
        LinearLayout.LayoutParams progressParams = new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        progressParams.topMargin = Ui.dp(this, 12);
        main.addView(progress, progressParams);
        main.addView(new View(this), new LinearLayout.LayoutParams(0, 0, 1));
        startButton = Ui.button(this, main, "Play", true, v -> startGame());
        accessButton = Ui.button(this, main, "Allow file access", false,
                v -> requestAllFilesAccess());
        packButton = Ui.button(this, main, "Select game pack (.zip)", true,
                v -> pickFile(REQUEST_PICK_PACK));
        installButton = Ui.button(this, main, "Select disc image (.iso)", true,
                v -> pickFile(REQUEST_PICK_ISO));
        cancelButton = Ui.button(this, main, "Cancel", false, v -> {
            if (installer != null) {
                installer.cancel.set(true);
            }
        });
        LinearLayout more = new LinearLayout(this);
        main.addView(more);
        for (Button button : new Button[] {
                Ui.button(this, more, "Controls", false,
                        v -> startActivity(new Intent(this, ControlsActivity.class))),
                Ui.button(this, more, "Advanced", false, v -> show(ADVANCED))}) {
            LinearLayout.LayoutParams params =
                    (LinearLayout.LayoutParams) button.getLayoutParams();
            params.width = 0;
            params.weight = 1;
            params.leftMargin = more.indexOfChild(button) > 0 ? Ui.dp(this, 8) : 0;
        }

        Ui.section(this, dlc, "Installed");
        dlcStatus = Ui.text(this, "", 14, Ui.MUTED);
        dlcStatus.setLineSpacing(0, 1.15f);
        dlc.addView(dlcStatus);
        Ui.button(this, dlc, "Install DLC package", false, v -> pickFile(REQUEST_PICK_DLC));
        dlcRemoveButton = Ui.button(this, dlc, "Remove all DLC", false, v -> {
            Dlc.removeAll(this);
            message = "";
            refresh();
        });

        // Settings are rows that step through their values, so a controller
        // can change them with A alone.
        Ui.section(this, settings, "Graphics");
        frameRateButton = Ui.row(this, settings, "Frame rate limit",
                v -> cycle(GameSettings.FRAME_RATE, FRAME_RATES));
        refereeButton = Ui.row(this, settings, "Referee",
                v -> toggleFlag(GameSettings.HIDE_REFEREE));
        upscalerButton = Ui.row(this, settings, "Upscaling", v -> cycleUpscaler());
        queuedFramesButton = Ui.row(this, settings, "Frames queued for the GPU",
                v -> cycle(GameSettings.FRAMES_IN_FLIGHT, QUEUED_FRAMES));

        Ui.section(this, settings, "Audio");
        audioDriverButton = Ui.row(this, settings, "Audio output", v -> {
            GameActivity.setAudioDriver(this,
                    GameActivity.audioDriver(this).isEmpty() ? "openslES" : "");
            refresh();
        });
        audioBufferButton = Ui.row(this, settings, "Audio buffer",
                v -> cycle(GameSettings.AUDIO_BUFFER, AUDIO_BUFFERS));
        punchSoundButton = Ui.row(this, settings, "Punch sound",
                v -> cycle(GameSettings.PUNCH_SOUND, PUNCH_SOUNDS));

        Ui.section(this, settings, "Controls");
        touchButton = Ui.row(this, settings, "Touch controls", v -> {
            String mode = GameActivity.touchControls(this);
            GameActivity.setTouchControls(this, mode.equals(GameActivity.TOUCH_AUTO)
                    ? GameActivity.TOUCH_ON : mode.equals(GameActivity.TOUCH_ON)
                    ? GameActivity.TOUCH_OFF : GameActivity.TOUCH_AUTO);
            refresh();
        });
        touchVibrationButton = Ui.row(this, settings, "Touch vibration", v -> {
            GameActivity.setTouchVibration(this, !GameActivity.touchVibration(this));
            refresh();
        });
        Ui.button(this, settings, "Remap buttons", false,
                v -> startActivity(new Intent(this, ControlsActivity.class)));

        Ui.section(this, settings, "App");
        updateRow = Ui.row(this, settings, "Check for updates", v -> checkForUpdate(true));
        packRow = Ui.row(this, settings, "Game pack", v -> pickFile(REQUEST_PICK_PACK));
        dlcRow = Ui.row(this, settings, "DLC", v -> show(DLC));
        logsRow = Ui.row(this, settings, "Send logs to GitHub", v -> askForLogKey());
        Ui.button(this, settings, "Export logs to a file", false, v -> exportLogs());

        Ui.section(this, settings, "About");
        TextView about = Ui.text(this, "Fisticuffs build " + versionName() + ". Based on FNC Reborn "
                + "by Whompay and FNC Reborn Android by zorcerer. Title update 2 and the unlocked "
                + "fighters: thanks to FNCReborn-TU2 by bjarnimaron.", 14, Ui.MUTED);
        about.setLineSpacing(0, 1.15f);
        settings.addView(about);

        Ui.section(this, advanced, "GPU driver");
        driverRow = Ui.row(this, advanced, "Driver", v -> chooseDriver());
        turnipButton = Ui.row(this, advanced, "Turnip rendering", v -> {
            GpuDriver.setTurnipMode(this,
                    TURNIP_MODES[(turnipMode() + 1) % TURNIP_MODES.length][0]);
            refresh();
        });

        Ui.section(this, advanced, "Rendering");
        msaaButton = Ui.row(this, advanced, "MSAA", v -> toggleFlag(GameSettings.MSAA));
        occlusionButton = Ui.row(this, advanced, "Occlusion queries", v -> toggleFlag(
                GameSettings.OCCLUSION_QUERIES));
        shaderStorageButton = Ui.row(this, advanced, "Shader storage", v -> toggleFlag(
                GameSettings.SHADER_STORAGE, true));
        boundAreaButton = Ui.row(this, advanced, "Bound render areas",
                v -> toggleFlag(GameSettings.BOUND_DRAW_AREA, true));
        directCopiesButton = Ui.row(this, advanced, "Direct picture copies",
                v -> toggleFlag(GameSettings.DIRECT_COPIES, true));
        sceneOnceButton = Ui.row(this, advanced, "Draw the scene once",
                v -> toggleFlag(GameSettings.SCENE_ONCE, true));
        submissionButton = Ui.row(this, advanced, "GPU submission",
                v -> cycle(GameSettings.SUBMIT_EVERY_DRAWS, SUBMIT_EVERY_DRAWS));
        readbackButton = Ui.row(this, advanced, "Texture readback", v -> cycleReadback());
        fpsButton = Ui.row(this, advanced, "Frame rate counter", v -> cycleFpsCounter());
        hintsButton = Ui.row(this, advanced, "Performance hints", v -> {
            FramePerformance.setEnabled(this, !FramePerformance.enabled(this));
            refresh();
        });

        Ui.section(this, advanced, "Frame generation");
        losslessStatus = Ui.text(this, "", 14, Ui.MUTED);
        losslessStatus.setLineSpacing(0, 1.15f);
        LinearLayout.LayoutParams losslessParams = new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        losslessParams.bottomMargin = Ui.dp(this, 8);
        advanced.addView(losslessStatus, losslessParams);
        Ui.button(this, advanced, "Import Lossless.dll", false,
                v -> pickFile(REQUEST_PICK_LOSSLESS));
        frameGenerationButton = Ui.row(this, advanced, "Frame generation",
                v -> cycle(GameSettings.FRAME_GENERATION, FRAME_GENERATION_MODES));
        frameGenerationModeButton = Ui.row(this, advanced, "Frame generation mode", v -> {
            try {
                GameSettings.setFlag(this, GameSettings.FRAME_GENERATION_PERFORMANCE,
                        !GameSettings.getFlag(this, GameSettings.FRAME_GENERATION_PERFORMANCE,
                                true));
                message = "";
            } catch (IOException e) {
                message = e.getMessage() != null ? e.getMessage() : e.toString();
            }
            refresh();
        });
        frameGenerationFlowButton = Ui.row(this, advanced, "Flow scale",
                v -> cycle(GameSettings.FRAME_GENERATION_FLOW, FRAME_GENERATION_FLOWS));
        losslessRemoveButton = Ui.button(this, advanced, "Remove Lossless.dll", false, v -> {
            FrameGeneration.remove(this);
            message = "";
            refresh();
        });

        Ui.section(this, advanced, "Diagnostics");
        driverTestButton = Ui.row(this, advanced, "Red lights test", v -> {
            GpuDriver.nextDriverTest(this);
            refresh();
        });
        audioDumpButton = Ui.row(this, advanced, "Record game audio",
                v -> cycle(GameSettings.AUDIO_DUMP_SECONDS, AUDIO_DUMP_SECONDS));
        profileButton = Ui.row(this, advanced, "Profiler", v -> {
            try {
                boolean on = !GameSettings.getFlag(this, GameSettings.PROFILE, false);
                GameSettings.setFlag(this, GameSettings.PROFILE, on);
                GameSettings.setFlag(this, GameSettings.GPU_TIMING, on);
                message = "";
            } catch (IOException e) {
                message = e.getMessage() != null ? e.getMessage() : e.toString();
            }
            refresh();
        });
        if (savedInstanceState != null) {
            pages.select(savedInstanceState.getInt("page", HOME));
        }
        if (!updateChecked) {
            updateChecked = true;
            checkForUpdate(false);
        }
    }

    private String versionName() {
        try {
            return getPackageManager().getPackageInfo(getPackageName(), 0).versionName;
        } catch (android.content.pm.PackageManager.NameNotFoundException e) {
            return "?";
        }
    }

    /** One tap with file access: a zip in Download. Without it Android asks where to save. */
    private void exportLogs() {
        if (!Storage.hasAllFilesAccess()) {
            Intent intent = new Intent(Intent.ACTION_CREATE_DOCUMENT);
            intent.addCategory(Intent.CATEGORY_OPENABLE);
            intent.setType("application/zip");
            intent.putExtra(Intent.EXTRA_TITLE, LogExporter.fileName());
            startActivityForResult(intent, REQUEST_SAVE_LOGS);
            return;
        }
        File downloads = android.os.Environment.getExternalStoragePublicDirectory(
                android.os.Environment.DIRECTORY_DOWNLOADS);
        downloads.mkdirs();
        File zip = new File(downloads, LogExporter.fileName());
        writeLogs(() -> new java.io.FileOutputStream(zip), "Logs saved: Download/" + zip.getName(),
                // So that a PC connected by USB sees the new file at once.
                () -> android.media.MediaScannerConnection.scanFile(getApplicationContext(),
                        new String[] {zip.getPath()}, null, null),
                zip::delete);
    }

    private interface Destination {
        java.io.OutputStream open() throws IOException;
    }

    private void writeLogs(Destination destination, String success, Runnable afterSuccess,
            Runnable afterFailure) {
        exporting = true;
        message = "Exporting the logs...";
        refresh();
        String appInfo = GameActivity.appInfo(this);
        new Thread(() -> {
            String result = success;
            try {
                LogExporter.export(this, appInfo, destination.open(), null);
                afterSuccess.run();
            } catch (IOException | RuntimeException e) {
                afterFailure.run();
                result = "Exporting the logs failed: "
                        + (e.getMessage() != null ? e.getMessage() : e.toString());
            }
            final String done = result;
            handler.post(() -> {
                exporting = false;
                message = done;
                refresh();
            });
        }, "LogExport").start();
    }

    private static String reason(Exception e) {
        if (e instanceof java.net.UnknownHostException || e instanceof java.net.SocketException
                || e instanceof java.net.SocketTimeoutException) {
            return "no internet connection.";
        }
        return e.getMessage() != null ? e.getMessage() : e.toString();
    }

    /** asked: the player pressed the button, so he also hears that there is nothing new. */
    private void checkForUpdate(boolean asked) {
        if (updating) {
            return;
        }
        if (asked) {
            message = "Checking for updates...";
            refresh();
        }
        new Thread(() -> {
            Updater.Release found = null;
            String result = "";
            try {
                found = Updater.check();
                if (asked && found == null) {
                    result = "This is the newest version (build " + BuildConfig.BUILD + ").";
                }
            } catch (IOException | RuntimeException e) {
                result = asked ? "Could not check for updates: " + reason(e) : "";
                android.util.Log.w("FNCReborn", "Update check failed", e);
            }
            final Updater.Release release = found;
            final String done = result;
            handler.post(() -> {
                if (release != null) {
                    update = release;
                }
                if (asked) {
                    message = done;
                }
                refresh();
            });
        }, "UpdateCheck").start();
    }

    private void installUpdate() {
        final Updater.Release release = update;
        if (release == null || updating) {
            return;
        }
        if (!getPackageManager().canRequestPackageInstalls()) {
            message = "Allow Fisticuffs to install apps, come back and press Update again.";
            refresh();
            startActivity(new Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                    Uri.parse("package:" + getPackageName())));
            return;
        }
        updating = true;
        message = "Downloading build " + release.build + "...";
        refresh();
        new Thread(() -> {
            try {
                File apk = Updater.download(this, release, percent -> handler.post(() ->
                        notice.setText("Downloading build " + release.build + "... "
                                + percent + "%")));
                handler.post(() -> {
                    message = "Installing build " + release.build
                            + "... The app closes; open it again.";
                    refresh();
                });
                Updater.install(this, apk, failure -> updateEnded(failure));
            } catch (IOException | RuntimeException e) {
                updateEnded("The update failed: " + reason(e));
            }
        }, "Update").start();
    }

    private void updateEnded(String result) {
        handler.post(() -> {
            updating = false;
            message = result;
            refresh();
        });
    }

    /** The key for LogUpload: paste one to turn sending on, or turn it off. */
    private void askForLogKey() {
        boolean on = LogUpload.on(this);
        android.widget.EditText key = new android.widget.EditText(this);
        key.setInputType(android.text.InputType.TYPE_CLASS_TEXT
                | android.text.InputType.TYPE_TEXT_VARIATION_PASSWORD);
        key.setHint(on ? "Paste a new key to replace the saved one" : "github_pat_...");
        android.app.AlertDialog.Builder dialog = new android.app.AlertDialog.Builder(this)
                .setTitle("Send logs to GitHub")
                .setMessage("After each game its logs go to your private repository "
                        + LogUpload.REPO + ". Paste a GitHub key that can write to that "
                        + "repository only. Never sent: game files and saves.")
                .setView(key)
                .setNegativeButton("Cancel", null)
                .setPositiveButton("Save", (d, which) -> {
                    String text = key.getText().toString().trim();
                    if (text.matches("[A-Za-z0-9_]+")) {
                        LogUpload.setKey(this, text);
                        sendLogs(true);
                    } else if (!text.isEmpty()) {
                        message = "That is not a GitHub key. It starts with github_pat_.";
                        refresh();
                    }
                });
        if (on) {
            dialog.setNeutralButton("Turn off", (d, which) -> {
                LogUpload.setKey(this, "");
                message = "Logs are no longer sent.";
                refresh();
            });
        }
        dialog.show();
    }

    /** Back from a game: its log goes up once nothing has written to it for a while. */
    private void sendNewLogs() {
        handler.removeCallbacks(sendNewLogs);
        if (exporting || !LogUpload.pending(this)) {
            return;
        }
        if (LogUpload.settled(this)) {
            sendLogs(false);
        } else {
            handler.postDelayed(sendNewLogs, LogUpload.SETTLED_MS / 2);
        }
    }

    private void sendLogs(boolean asked) {
        if (exporting) {
            return;
        }
        exporting = true;
        if (asked) {
            message = "Sending the logs...";
        }
        refresh();
        String appInfo = GameActivity.appInfo(this);
        new Thread(() -> {
            String result = "Logs sent.";
            try {
                LogUpload.send(this, appInfo, asked);
            } catch (IOException | RuntimeException e) {
                result = "Logs not sent: " + reason(e);
            }
            final String done = result;
            handler.post(() -> {
                exporting = false;
                message = done;
                refresh();
            });
        }, "LogUpload").start();
    }

    private void installPack(Uri zip) {
        message = "Installing the game pack...";
        refresh();
        new Thread(() -> {
            String result = "Game pack installed.";
            try (InputStream in = getContentResolver().openInputStream(zip)) {
                if (in == null) {
                    throw new IOException("Could not open the selected file.");
                }
                GamePack.install(this, in);
            } catch (IOException | RuntimeException e) {
                result = e.getMessage() != null ? e.getMessage() : e.toString();
            }
            final String done = result;
            handler.post(() -> {
                message = done;
                refresh();
            });
        }, "GamePack").start();
    }

    private void show(int index) {
        pages.select(index);
        message = "";
        refresh();
        if (index != HOME) {
            pages.get(index).requestFocus(View.FOCUS_DOWN);
        }
    }

    /** Back (B on a controller) leads to the first page before it closes the app. */
    @Override
    public void onBackPressed() {
        if (pages.selected() != HOME) {
            show(HOME);
        } else {
            super.onBackPressed();
        }
    }

    private void cycleFpsCounter() {
        GameActivity.setFpsCounter(this, (GameActivity.fpsCounter(this) + 1) % 3);
        refresh();
    }

    /** What fits in the scoreboard's cell: the version in a driver's name, such as V39. */
    private static String shortDriver(String name) {
        if (name == null) {
            return "System";
        }
        java.util.regex.Matcher version =
                java.util.regex.Pattern.compile("\\b[A-Za-z]\\d+(\\.\\d+)*\\b").matcher(name);
        return version.find() ? version.group() : "Custom";
    }

    private void toggleFlag(String key) {
        toggleFlag(key, false);
    }

    /** @param fallback what the setting is while it was never changed */
    private void toggleFlag(String key, boolean fallback) {
        try {
            GameSettings.setFlag(this, key, !GameSettings.getFlag(this, key, fallback));
            message = "";
        } catch (IOException e) {
            message = e.getMessage() != null ? e.getMessage() : e.toString();
        }
        refresh();
    }

    @Override
    protected void onSaveInstanceState(Bundle outState) {
        super.onSaveInstanceState(outState);
        if (pages != null) {
            outState.putInt("page", pages.selected());
        }
    }

    @Override
    protected void onResume() {
        super.onResume();
        refresh();
        sendNewLogs();
    }

    @Override
    protected void onPause() {
        handler.removeCallbacks(sendNewLogs);
        super.onPause();
    }

    private void refresh() {
        boolean installing = installer != null;
        boolean access = Storage.hasAllFilesAccess();
        boolean installed = Storage.isGameInstalled(this);

        GamePack.State pack = GamePack.state(this);
        boolean packUsable = GamePack.usable(this);
        boolean ready = installed && packUsable && !installing;

        StringBuilder text = new StringBuilder();
        if (!packUsable && !installing) {
            text.append(pack == GamePack.State.MISSING
                    ? "No game pack yet. Select Fisticuffs-game.zip, which the build on your PC "
                            + "makes from your own disc."
                    : "This version of the app needs a new game pack. Run the build on your PC "
                            + "and select the new Fisticuffs-game.zip.");
        } else if (installing) {
            text.append("Installing the game files...");
        } else if (installed) {
            text.append("Ready to play.");
            if (pack == GamePack.State.OLD) {
                text.append(" A newer game pack can be built on your PC.");
            }
        } else {
            text.append("Game files not installed yet.\n\n")
                    .append("Select the disc image (.iso) of your own copy of Fight Night Champion ")
                    .append("for Xbox 360 (USA, Europe). The game files are copied into the ")
                    .append("app's private storage; about 5.5 GB is needed.");
        }
        File oldGame = Storage.oldGameFolder(this);
        if (oldGame != null && !installing) {
            text.append("\n\nAn older copy of the game files is in\n").append(oldGame)
                    .append(installed ? "\nIt is no longer used; delete it to free the space."
                                      : "\nThis version reads them from private storage, so "
                                              + "select your disc image again. Afterwards you "
                                              + "can delete the old folder.");
        }
        if (!access && !installing) {
            text.append("\n\nWithout file access, saves, settings and the log are kept in the ")
                    .append("app's own folder, which file managers cannot open.");
        }
        String driver = GpuDriver.displayName(this);
        String gpu = GpuInfo.name(this);
        if (!gpu.isEmpty()) {
            text.append("\n").append(gpu);
            if (!GpuInfo.isAdreno(this)) {
                text.append("\nOnly tested on Adreno graphics chips.");
            }
        }
        text.append(gpu.isEmpty() ? "\n" : ", ")
                .append(driver != null ? driver : "system driver");
        status.setText(text);
        boolean home = pages.selected() == HOME;
        boolean offer = home && update != null && !updating && !installing;
        String shown = message;
        if (offer && shown.isEmpty()) {
            shown = "Build " + update.build + " is out (this is build " + BuildConfig.BUILD + ")."
                    + (update.notes.isEmpty() ? "" : "\n" + (update.notes.length() > 400
                            ? update.notes.substring(0, 400) + "..." : update.notes));
            if (!update.packAbi.isEmpty() && !update.packAbi.equals(GamePack.abi(this))) {
                shown += "\nIt needs a new game pack: after updating, run the build on your PC "
                        + "before you can play again.";
            }
        }
        notice.setText(shown);
        notice.setVisibility(shown.isEmpty() ? View.GONE : View.VISIBLE);
        updateButton.setVisibility(offer ? View.VISIBLE : View.GONE);
        if (offer) {
            updateButton.setText("Update to build " + update.build);
        }
        homeButton.setVisibility(home ? View.GONE : View.VISIBLE);
        settingsButton.setVisibility(home ? View.VISIBLE : View.GONE);

        accessButton.setVisibility(!access && !installing ? View.VISIBLE : View.GONE);
        packButton.setVisibility(!packUsable && !installing ? View.VISIBLE : View.GONE);
        installButton.setVisibility(!installed && packUsable && !installing ? View.VISIBLE : View.GONE);
        cancelButton.setVisibility(installing ? View.VISIBLE : View.GONE);
        progress.setVisibility(installing ? View.VISIBLE : View.GONE);
        startButton.setVisibility(ready ? View.VISIBLE : View.GONE);
        exportButton.setEnabled(!exporting);
        boolean sending = LogUpload.on(this);
        exportButton.setText(sending ? "Send logs" : "Export logs");
        updateRow.set("Build " + BuildConfig.BUILD, "Also checked each time the app opens");
        packRow.set(pack == GamePack.State.MISSING ? "None" : "Build " + GamePack.build(this),
                pack == GamePack.State.CURRENT ? "Up to date" : pack == GamePack.State.OLD
                        ? "Works; a newer one can be built on your PC" : "Select the .zip your PC made");
        logsRow.set(sending ? "On" : "Off", sending ? "After each game, to " + LogUpload.REPO
                : "Needs a GitHub key");
        int frameRate = GameSettings.get(this, GameSettings.FRAME_RATE, 30);
        frameRateButton.set(frameRate + " fps", frameRate == 30
                ? "The original, recommended"
                : "The game was made for 30. Above it, more knockouts are reported");
        frameRateCell.set(String.valueOf(frameRate));
        upscalerCell.set(UPSCALERS[upscaler()][1].split(" ")[0]);
        driverCell.set(shortDriver(driver));
        driverRow.set(driver != null ? driver : "System driver", "Add, switch or delete drivers");
        upscalerButton.set(UPSCALERS[upscaler()][1],
                "From the game's own 1280 x 720 to your screen");
        boolean hideReferee = GameSettings.getFlag(this, GameSettings.HIDE_REFEREE, false);
        String[] punchSound = PUNCH_SOUND_LABELS[Math.max(0, Math.min(2,
                GameSettings.get(this, GameSettings.PUNCH_SOUND, 0)))];
        punchSoundButton.set(punchSound[0], punchSound[1]);
        refereeCell.set(hideReferee ? "Hidden" : "Shown");
        refereeButton.set(hideReferee ? "Hidden" : "Shown", hideReferee
                ? "He still counts and stops fights; you just don't see him" : null);
        msaaButton.set(GameSettings.getFlag(this, GameSettings.MSAA, false) ? "On" : "Off",
                "Off creates single-sample surfaces, so there is no MSAA pass.");
        occlusionButton.set(
                GameSettings.getFlag(this, GameSettings.OCCLUSION_QUERIES, false) ? "On" : "Off",
                "Off lets predicated draws run without waiting for GPU sample counts.");
        shaderStorageButton.set(
                GameSettings.getFlag(this, GameSettings.SHADER_STORAGE, true) ? "On" : "Off",
                "Prepares the effects of earlier games at the start, for fewer stutters");
        boundAreaButton.set(
                GameSettings.getFlag(this, GameSettings.BOUND_DRAW_AREA, true) ? "On" : "Off",
                "Passes load and store only the area they draw to");
        directCopiesButton.set(
                GameSettings.getFlag(this, GameSettings.DIRECT_COPIES, true) ? "On" : "Off",
                "Less work for the graphics chip. Switch off if something looks wrong");
        sceneOnceButton.set(
                GameSettings.getFlag(this, GameSettings.SCENE_ONCE, true) ? "On" : "Off",
                "The game sends the ring three times. Switch off if something looks wrong");
        int queued = GameSettings.get(this, GameSettings.FRAMES_IN_FLIGHT, QUEUED_FRAMES[0]);
        queuedFramesButton.set(String.valueOf(queued), queued <= 1 ? "Least input lag"
                : queued == 2 ? "Default" : "Smoothest, most input lag");
        readbackButton.set(READBACK_LABELS[readback()], READBACK_NOTES[readback()]);
        boolean earlySubmission = GameSettings.get(this, GameSettings.SUBMIT_EVERY_DRAWS, 0) > 0;
        submissionButton.set(earlySubmission ? "Early (experimental)" : "Normal",
                earlySubmission
                        ? "Starts GPU work sooner. Not tried here; switch back if something "
                                + "looks wrong"
                        : null);
        int fpsCounter = GameActivity.fpsCounter(this);
        fpsCell.set(fpsCounter == GameActivity.FPS_STATS ? "Stats"
                : fpsCounter == GameActivity.FPS_ONLY ? "On" : "Off");
        fpsButton.set(fpsCounter == GameActivity.FPS_STATS ? "With CPU, GPU, temperature, fan and RAM"
                : fpsCounter == GameActivity.FPS_ONLY ? "On" : "Off",
                fpsCounter == GameActivity.FPS_STATS ? "What the device lets the app read" : null);
        touchVibrationButton.set(GameActivity.touchVibration(this) ? "On" : "Off",
                "A short buzz when you press a touch button");
        hintsButton.set(FramePerformance.enabled(this) ? "On" : "Off",
                "Asks Android for higher clocks when frames run late");
        String touch = GameActivity.touchControls(this);
        touchButton.set(touch.equals(GameActivity.TOUCH_AUTO) ? "Auto"
                        : touch.equals(GameActivity.TOUCH_ON) ? "On" : "Off",
                touch.equals(GameActivity.TOUCH_AUTO)
                        ? "Shown when no controller is connected; hidden once one is used"
                        : touch.equals(GameActivity.TOUCH_ON) ? "Always shown" : null);
        audioDriverButton.set(GameActivity.audioDriver(this).isEmpty() ? "AAudio" : "OpenSL ES",
                GameActivity.audioDriver(this).isEmpty() ? "Default" : null);
        int audioBuffer = GameSettings.get(this, GameSettings.AUDIO_BUFFER, AUDIO_BUFFERS[0]);
        audioBufferButton.set(Math.round(audioBuffer / 48.0) + " ms",
                audioBuffer == AUDIO_BUFFERS[0] ? "Default"
                        : "More delay, for sound that crackles");
        turnipButton.set(TURNIP_MODES[turnipMode()][1], "Only for a Mesa Turnip driver");
        int driverTest = GpuDriver.driverTest(this);
        driverTestButton.set(driverTest == 0 ? "Off" : "Test " + driverTest,
                driverTest == 0 ? "Only for a Mesa Turnip driver"
                        : "Slow. Turn it off again to play");
        int dump = GameSettings.get(this, GameSettings.AUDIO_DUMP_SECONDS, 0);
        audioDumpButton.set(dump > 0 ? "First " + dump + " s" : "Off",
                dump > 0 ? "Saved as audio_dump.wav in the Fisticuffs folder" : null);
        profileButton.set(GameSettings.getFlag(this, GameSettings.PROFILE, false) ? "On" : "Off",
                "Writes timings to FNCReborn.log");
        for (View row : new View[] {updateRow, versionButton, packRow, driverRow, driverCell, frameRateCell,
                upscalerCell, frameRateButton, refereeButton, refereeCell, punchSoundButton,
                msaaButton,
                occlusionButton, shaderStorageButton, boundAreaButton, directCopiesButton,
                sceneOnceButton, upscalerButton,
                queuedFramesButton, submissionButton, readbackButton, fpsButton, hintsButton,
                touchButton, touchVibrationButton, audioDriverButton, frameGenerationButton,
                frameGenerationModeButton, frameGenerationFlowButton,
                audioBufferButton, turnipButton, driverTestButton, audioDumpButton,
                profileButton}) {
            row.setEnabled(!installing);
        }
        boolean lossless = FrameGeneration.hasDll(this);
        losslessStatus.setText(lossless
                ? "Lossless.dll imported. Frame generation shows extra frames between the "
                        + "game's own, which adds input lag and work for the graphics "
                        + "chip. Not tried here."
                : "Frame generation uses Lossless Scaling's algorithm (lsfg-vk). Import "
                        + "Lossless.dll from your own copy of Lossless Scaling (Steam); "
                        + "Fisticuffs doesn't include it, and hasn't been tested with it.");
        int generated = GameSettings.get(this, GameSettings.FRAME_GENERATION, 0);
        int gameFps = GameSettings.get(this, GameSettings.FRAME_RATE, 30);
        frameGenerationButton.set(generated <= 0 ? "Off"
                        : (generated + 1) + "x (" + (gameFps * (generated + 1)) + " fps)",
                generated > 0 ? "The display is asked for " + (gameFps * (generated + 1))
                        + " Hz" : null);
        frameGenerationButton.setVisibility(lossless ? View.VISIBLE : View.GONE);
        boolean performance =
                GameSettings.getFlag(this, GameSettings.FRAME_GENERATION_PERFORMANCE, true);
        frameGenerationModeButton.set(performance ? "Performance" : "Quality",
                performance ? "Lighter; more artifacts" : "Fewer artifacts; more GPU work");
        int flow = GameSettings.get(this, GameSettings.FRAME_GENERATION_FLOW, 70);
        frameGenerationFlowButton.set(flow + "%",
                "Higher follows fast and blurred motion better; more GPU work");
        boolean frameGenerationOn = lossless
                && GameSettings.get(this, GameSettings.FRAME_GENERATION, 0) > 0;
        frameGenerationModeButton.setVisibility(frameGenerationOn ? View.VISIBLE : View.GONE);
        frameGenerationFlowButton.setVisibility(frameGenerationOn ? View.VISIBLE : View.GONE);
        losslessRemoveButton.setVisibility(lossless && !installing ? View.VISIBLE : View.GONE);
        java.util.List<String> dlc = Dlc.installed(this);
        int[] dlcQueue = Dlc.pendingAndFailed(this);
        StringBuilder dlcText = new StringBuilder();
        if (dlcCopying) {
            dlcText.append("Copying the package…");
        } else if (dlc.isEmpty() && dlcQueue[0] == 0) {
            dlcText.append("Install DLC from your own Xbox 360 content packages (LIVE or PIRS "
                    + "files). Fisticuffs doesn't include or download DLC, and hasn't been tested with it yet.");
        } else {
            for (String name : dlc) {
                dlcText.append(dlcText.length() > 0 ? "\n" : "").append("• ").append(name);
            }
            if (dlcQueue[0] > 0) {
                dlcText.append(dlcText.length() > 0 ? "\n" : "").append(dlcQueue[0])
                        .append(dlcQueue[0] == 1 ? " package" : " packages")
                        .append(" installed at the next game start");
            }
        }
        if (dlcQueue[1] > 0) {
            dlcText.append("\n").append(dlcQueue[1])
                    .append(dlcQueue[1] == 1 ? " package" : " packages")
                    .append(" could not be installed (see FNCReborn.log)");
        }
        dlcStatus.setText(dlcText);
        dlcRow.set(dlc.isEmpty() ? "None" : dlc.size() + " installed", "Your own Xbox 360 DLC packages");
        dlcRemoveButton.setVisibility(!dlc.isEmpty() || dlcQueue[0] > 0 || dlcQueue[1] > 0
                ? View.VISIBLE : View.GONE);
        // Nothing focused yet, or what was focused is gone.
        if (home && ready && getCurrentFocus() == null) {
            startButton.requestFocus();
        }
    }

    private void requestAllFilesAccess() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            return;
        }
        Intent intent = new Intent(Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION,
                Uri.parse("package:" + getPackageName()));
        try {
            startActivity(intent);
        } catch (RuntimeException e) {
            startActivity(new Intent(Settings.ACTION_MANAGE_ALL_FILES_ACCESS_PERMISSION));
        }
    }

    private void pickFile(int request) {
        Intent intent = new Intent(Intent.ACTION_OPEN_DOCUMENT);
        intent.addCategory(Intent.CATEGORY_OPENABLE);
        intent.setType("*/*");
        startActivityForResult(intent, request);
    }

    @Override
    protected void onActivityResult(int requestCode, int resultCode, Intent data) {
        super.onActivityResult(requestCode, resultCode, data);
        if (resultCode != RESULT_OK || data == null || data.getData() == null) {
            return;
        }
        if (requestCode == REQUEST_SAVE_LOGS) {
            final Uri zip = data.getData();
            writeLogs(() -> {
                java.io.OutputStream out = getContentResolver().openOutputStream(zip, "w");
                if (out == null) {
                    throw new IOException("Could not open the destination file.");
                }
                return out;
            }, "Logs saved.", () -> {}, () -> {});
            return;
        }
        if (requestCode == REQUEST_PICK_DLC) {
            final Uri dlcPackage = data.getData();
            dlcCopying = true;
            message = "";
            refresh();
            new Thread(() -> {
                String result = "DLC package added; it's installed when the game next starts.";
                try {
                    Dlc.queue(this, dlcPackage);
                } catch (IOException | RuntimeException e) {
                    result = e.getMessage() != null ? e.getMessage() : e.toString();
                }
                final String done = result;
                handler.post(() -> {
                    dlcCopying = false;
                    message = done;
                    refresh();
                });
            }, "DlcCopy").start();
            return;
        }
        if (requestCode == REQUEST_PICK_DRIVER) {
            installDriver(data.getData());
            return;
        }
        if (requestCode == REQUEST_PICK_PACK) {
            installPack(data.getData());
            return;
        }
        if (requestCode == REQUEST_PICK_LOSSLESS) {
            try {
                FrameGeneration.importDll(this, data.getData());
                message = "Lossless.dll imported.";
            } catch (IOException e) {
                message = e.getMessage() != null ? e.getMessage() : e.toString();
            }
            refresh();
            return;
        }
        if (requestCode != REQUEST_PICK_ISO) {
            return;
        }
        final Uri iso = data.getData();
        final File game = Storage.gameFolder(this);
        final IsoInstaller running = new IsoInstaller();
        installer = running;
        pages.select(HOME);
        message = "";
        refresh();
        updateProgress(running);

        new Thread(() -> {
            String error = "";
            try (ParcelFileDescriptor descriptor = getContentResolver().openFileDescriptor(iso, "r")) {
                if (descriptor == null) {
                    throw new IOException("Could not open the selected file.");
                }
                Storage.prepare(this);
                try (FileInputStream stream = new FileInputStream(descriptor.getFileDescriptor());
                        FileChannel channel = stream.getChannel()) {
                    running.install(channel, game);
                }
            } catch (IOException | RuntimeException e) {
                error = e.getMessage() != null ? e.getMessage() : e.toString();
            }
            final String result = error;
            handler.post(() -> {
                installer = null;
                message = result;
                refresh();
            });
        }, "IsoInstaller").start();
    }

    /** Moves a setting on to the next of its allowed values. */
    private void cycle(String key, int[] values) {
        int current = GameSettings.get(this, key, values[0]);
        int next = values[0];
        for (int i = 0; i < values.length; i++) {
            if (values[i] == current) {
                next = values[(i + 1) % values.length];
            }
        }
        try {
            GameSettings.set(this, key, next);
            message = "";
        } catch (IOException e) {
            message = e.getMessage() != null ? e.getMessage() : e.toString();
        }
        refresh();
    }

    /** Index into UPSCALERS of the current setting; bilinear when it is not set. */
    private int upscaler() {
        String effect = GameSettings.getText(this, GameSettings.PRESENT_EFFECT);
        for (int i = 0; i < UPSCALERS.length; i++) {
            if (UPSCALERS[i][0].equals(effect)) {
                return i;
            }
        }
        return UPSCALERS.length - 1;
    }

    private void cycleUpscaler() {
        try {
            GameSettings.setText(this, GameSettings.PRESENT_EFFECT,
                    UPSCALERS[(upscaler() + 1) % UPSCALERS.length][0]);
            message = "";
        } catch (IOException e) {
            message = e.getMessage() != null ? e.getMessage() : e.toString();
        }
        refresh();
    }

    /**
     * How results the game draws on the GPU get back to its CPU side (clothing,
     * skin): 0 skips the ones repeated every frame, 1 copies those a frame
     * late, 2 copies everything at once. Slower with each step.
     */
    private int readback() {
        String mode = GameSettings.getText(this, GameSettings.READBACK);
        if (mode.equals("none")) {
            return 3;
        }
        if (!mode.equals("smart")) {
            return 2;
        }
        return GameSettings.getFlag(this, GameSettings.READBACK_SKIP, false) ? 0 : 1;
    }

    /**
     * Up to 1.0.0 the settings file started with "fast" readback, which skips
     * copies the game sometimes needs: fighters and the ring ropes could vanish
     * for a moment. Switches an existing "fast" setting to "careful" once; a
     * user who picks "fast" again afterwards keeps it.
     */
    private void useCarefulReadbackOnce() {
        android.content.SharedPreferences prefs = getSharedPreferences("ui", MODE_PRIVATE);
        if (prefs.getBoolean("readback_careful_default", false)) {
            return;
        }
        try {
            if (Storage.isGameInstalled(this) || new File(Storage.home(this), "FNCReborn.toml").isFile()) {
                if (readback() == 0) {
                    GameSettings.setFlag(this, GameSettings.READBACK_SKIP, false);
                }
            }
            prefs.edit().putBoolean("readback_careful_default", true).apply();
        } catch (IOException e) {
            // Tried again on the next start.
        }
    }

    private void cycleReadback() {
        int next = (readback() + 1) % READBACK_LABELS.length;
        try {
            GameSettings.setText(this, GameSettings.READBACK,
                    next == 3 ? "none" : next == 2 ? "full" : "smart");
            GameSettings.setFlag(this, GameSettings.READBACK_SKIP, next == 0);
            message = "";
        } catch (IOException e) {
            message = e.getMessage() != null ? e.getMessage() : e.toString();
        }
        refresh();
    }

    private int turnipMode() {
        String mode = GpuDriver.turnipMode(this);
        for (int i = 0; i < TURNIP_MODES.length; i++) {
            if (TURNIP_MODES[i][0].equals(mode)) {
                return i;
            }
        }
        return 0;
    }

    /** All drivers in a list: tap one to use it. They stay until they are deleted. */
    private void chooseDriver() {
        List<File> drivers = GpuDriver.installed(this);
        File current = GpuDriver.current(this);
        String[] names = new String[drivers.size() + 1];
        names[0] = "System driver";
        int selected = 0;
        for (int i = 0; i < drivers.size(); i++) {
            names[i + 1] = GpuDriver.displayName(drivers.get(i));
            if (drivers.get(i).equals(current)) {
                selected = i + 1;
            }
        }
        android.app.AlertDialog.Builder dialog = new android.app.AlertDialog.Builder(this)
                .setTitle("GPU driver")
                .setSingleChoiceItems(names, selected, (d, which) -> {
                    GpuDriver.use(this, which == 0 ? null : drivers.get(which - 1));
                    message = "";
                    d.dismiss();
                    refresh();
                })
                .setPositiveButton("Add (.zip)", (d, which) -> pickFile(REQUEST_PICK_DRIVER))
                .setNegativeButton("Close", null);
        if (!drivers.isEmpty()) {
            dialog.setNeutralButton("Delete...", (d, which) -> deleteDriver(drivers));
        }
        dialog.show();
    }

    private void deleteDriver(List<File> drivers) {
        String[] names = new String[drivers.size()];
        for (int i = 0; i < names.length; i++) {
            names[i] = GpuDriver.displayName(drivers.get(i));
        }
        new android.app.AlertDialog.Builder(this)
                .setTitle("Delete which driver?")
                .setItems(names, (list, which) -> new android.app.AlertDialog.Builder(this)
                        .setMessage("Delete " + names[which] + "?")
                        .setPositiveButton("Delete", (d, button) -> {
                            GpuDriver.delete(drivers.get(which));
                            message = "";
                            refresh();
                        })
                        .setNegativeButton("Cancel", null)
                        .show())
                .setNegativeButton("Cancel", null)
                .show();
    }

    private void installDriver(Uri zip) {
        try (InputStream in = getContentResolver().openInputStream(zip)) {
            if (in == null) {
                throw new IOException("Could not open the selected file.");
            }
            GpuDriver.install(this, in);
            message = "";
        } catch (IOException | RuntimeException e) {
            message = e.getMessage() != null ? e.getMessage() : e.toString();
        }
        refresh();
    }

    private void updateProgress(IsoInstaller running) {
        if (installer != running) {
            return;
        }
        long total = running.bytesTotal.get();
        long done = running.bytesDone.get();
        progress.setProgress(total > 0 ? (int) (done * 1000 / total) : 0);
        if (total > 0) {
            status.setText("Installing the game files... " + (done >> 20) + " of " + (total >> 20)
                    + " MB");
        }
        handler.postDelayed(() -> updateProgress(running), 250);
    }

    private void startGame() {
        try {
            Storage.prepare(this);
            GamePack.applyUpdate(this);
            // The profiler switch covers the GPU timer as well, also in a
            // settings file written before there was one.
            if (GameSettings.getFlag(this, GameSettings.PROFILE, false)
                    != GameSettings.getFlag(this, GameSettings.GPU_TIMING, false)) {
                GameSettings.setFlag(this, GameSettings.GPU_TIMING,
                        GameSettings.getFlag(this, GameSettings.PROFILE, false));
            }
        } catch (IOException e) {
            message = e.getMessage() != null ? e.getMessage() : e.toString();
            refresh();
            return;
        }
        startActivity(new Intent(this, GameActivity.class));
    }
}

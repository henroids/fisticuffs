package io.github.fncreborn.android;

import android.app.Activity;
import android.content.Context;
import android.os.Handler;
import android.os.Looper;
import android.view.Gravity;
import android.view.View;
import android.widget.Button;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.TextView;

import java.util.function.IntFunction;
import java.util.function.LongSupplier;

/**
 * Buttons over the game to find which meshes draw the referee: half of what is on screen is
 * hidden, the player says whether he is gone, and so on until one mesh is left. The log gets
 * the answers ([FNC-FIND]). Temporary: goes once the referee setting is made.
 */
final class MeshFinder {
    private static final int REPORT = 0, START = 1, GONE = 2, STILL_THERE = 3;
    // Of fnc_draw_finder.cpp.
    private static final int IDLE = 0, FOUND = 3;

    private final Handler handler = new Handler(Looper.getMainLooper());
    private final LongSupplier frames;
    private final IntFunction<int[]> finder;
    private final TextView text;
    private final Button start, gone, stillThere;

    static boolean enabled(Context context) {
        return context.getSharedPreferences("ui", Context.MODE_PRIVATE)
                .getBoolean("mesh_finder", false);
    }

    static void setEnabled(Context context, boolean enabled) {
        context.getSharedPreferences("ui", Context.MODE_PRIVATE).edit()
                .putBoolean("mesh_finder", enabled).apply();
    }

    MeshFinder(Activity activity, LongSupplier frames, IntFunction<int[]> finder) {
        this.frames = frames;
        this.finder = finder;
        LinearLayout column = new LinearLayout(activity);
        column.setOrientation(LinearLayout.VERTICAL);
        column.setBackgroundColor(0xAA000000);
        text = Ui.text(activity, "", 14, Ui.TEXT);
        text.setGravity(Gravity.CENTER);
        column.addView(text);
        LinearLayout row = new LinearLayout(activity);
        column.addView(row);
        start = button(activity, row, "Start", START);
        gone = button(activity, row, "It's gone", GONE);
        stillThere = button(activity, row, "Still there", STILL_THERE);
        column.setVisibility(View.GONE);
        activity.addContentView(column, new FrameLayout.LayoutParams(Ui.dp(activity, 420),
                FrameLayout.LayoutParams.WRAP_CONTENT, Gravity.TOP | Gravity.CENTER_HORIZONTAL));
        waitForGame(column);
    }

    private Button button(Context context, LinearLayout row, String label, int command) {
        Button button = Ui.button(context, row, label, false, v -> run(command));
        button.setLayoutParams(new LinearLayout.LayoutParams(0,
                LinearLayout.LayoutParams.WRAP_CONTENT, 1));
        // The controller stays with the game.
        button.setFocusable(false);
        return button;
    }

    // The graphics library is loaded by the game, some time after the activity starts.
    private void waitForGame(View view) {
        boolean ready;
        try {
            ready = frames.getAsLong() > 0;
        } catch (UnsatisfiedLinkError e) {
            ready = false;
        }
        if (!ready) {
            handler.postDelayed(() -> waitForGame(view), 500);
            return;
        }
        // Already in memory; this lets Java find its functions.
        System.loadLibrary("rexgpu-xenos");
        view.setVisibility(View.VISIBLE);
        run(REPORT);
    }

    private void run(int command) {
        int[] state = finder.apply(command);
        int step = state[0], left = state[1], parts = state[2];
        boolean asking = step != IDLE && step != FOUND;
        if (asking) {
            text.setText("Look at one part of him. Is it gone? (" + left + " left)");
        } else if (step == FOUND) {
            text.setText("Found part " + parts + ". It stays hidden. Pick another part and press Next");
        } else if (command == REPORT) {
            text.setText("Pause with the referee in view, pick one part of him, press Start");
        } else {
            text.setText("Lost it. Press Start to try again");
        }
        start.setText(asking ? "Start over" : step == FOUND ? "Next" : "Start");
        gone.setEnabled(asking);
        stillThere.setEnabled(asking);
        gone.setAlpha(asking ? 1 : 0.4f);
        stillThere.setAlpha(asking ? 1 : 0.4f);
    }
}

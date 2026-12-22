package io.github.fncreborn.android;

import android.content.Context;
import android.graphics.Bitmap;
import android.graphics.BitmapShader;
import android.graphics.Canvas;
import android.graphics.Paint;
import android.graphics.Shader;
import android.os.SystemClock;
import android.view.View;

import java.util.Random;

/**
 * The launcher's background: a scoreboard of unlit light bulbs, with boxing
 * gloves in dim amber bulbs marching across it one bulb at a time. A tap puts a
 * glove out for a few seconds. Nothing runs while the launcher isn't visible,
 * so it costs the game nothing.
 */
final class BulbBoard extends View {
    // The app's glove, one character a bulb; the dots inside it are its seams.
    private static final String[] GLOVE = {
        "....##########....",
        "...############...",
        "..##############..",
        "..###############.",
        "...##############.",
        ".###.#############",
        "####.#############",
        "####.#############",
        "#####.##########.#",
        "######.########.##",
        "#######........###",
        ".#################",
        ".################.",
        "..###############.",
        "..###############.",
        "...#############..",
        "....###########...",
        "..............#...",
        "....#.#######.#...",
        "....#.#######.#...",
        "....#.#######.#...",
        "....#.........#...",
        "....###########...",
        ".....#########....",
    };
    private static final float[] TILTS = {-16, 12, 24};
    private static final float PITCH_DP = 5;
    private static final int UNLIT = 0xFF141912, LIT = 0xFF58421D;
    private static final long TICK_MS = 180, OUT_MS = 5000;

    private static final class Glove {
        int look;       // which of the pictures
        int row;        // its top, in bulbs
        int start;      // its place on the loop at time 0, in bulbs
        int ticks;      // ticks per step
        int loop;       // bulbs until it comes round again
        long outUntil;
    }

    private final int pitch;
    private final Paint board = new Paint();
    private final Bitmap[] looks = new Bitmap[TILTS.length * 2];
    private final Runnable tick = this::tick;
    private Glove[] gloves = new Glove[0];
    private boolean visible;

    BulbBoard(Context context) {
        super(context);
        pitch = Math.max(4, Ui.dp(context, PITCH_DP));
        Bitmap bulb = Bitmap.createBitmap(pitch, pitch, Bitmap.Config.ARGB_8888);
        Canvas canvas = new Canvas(bulb);
        canvas.drawColor(Ui.BACKGROUND);
        bulb(canvas, 0, 0, UNLIT);
        board.setShader(new BitmapShader(bulb, Shader.TileMode.REPEAT, Shader.TileMode.REPEAT));
        for (int i = 0; i < looks.length; i++) {
            looks[i] = look(TILTS[i / 2], i % 2 == 1);
        }
    }

    private void bulb(Canvas canvas, int column, int row, int color) {
        Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);
        paint.setColor(color);
        canvas.drawCircle((column + 0.5f) * pitch, (row + 0.5f) * pitch, pitch * 0.38f, paint);
    }

    /** The glove turned by some degrees and lit on the board's own grid. */
    private Bitmap look(float degrees, boolean mirrored) {
        int size = 32;
        Bitmap bitmap = Bitmap.createBitmap(size * pitch, size * pitch, Bitmap.Config.ARGB_8888);
        Canvas canvas = new Canvas(bitmap);
        double angle = Math.toRadians(degrees);
        int height = GLOVE.length, width = GLOVE[0].length();
        for (int y = 0; y < size; y++) {
            for (int x = 0; x < size; x++) {
                double dx = x - size / 2.0, dy = y - size / 2.0;
                int column = (int) Math.floor(dx * Math.cos(angle) + dy * Math.sin(angle) + width / 2.0);
                int row = (int) Math.floor(-dx * Math.sin(angle) + dy * Math.cos(angle) + height / 2.0);
                if (row < 0 || row >= height || column < 0 || column >= width) {
                    continue;
                }
                if (GLOVE[row].charAt(mirrored ? width - 1 - column : column) == '#') {
                    bulb(canvas, x, y, LIT);
                }
            }
        }
        return bitmap;
    }

    @Override
    protected void onSizeChanged(int width, int height, int oldWidth, int oldHeight) {
        int columns = width / pitch + 1, rows = height / pitch + 1, size = looks[0].getWidth() / pitch;
        Random random = new Random();
        // Lanes a glove high, with the gloves of a lane spread over its loop.
        int lanes = Math.max(1, Math.round(rows / (float) size)), perLane = Math.max(1, columns / (size + 12));
        gloves = new Glove[lanes * perLane];
        for (int i = 0; i < gloves.length; i++) {
            int lane = i / perLane;
            Glove glove = new Glove();
            glove.look = random.nextInt(looks.length);
            glove.row = lane * rows / lanes + (rows / lanes - size) / 2 + random.nextInt(5) - 2;
            glove.loop = columns + size;
            glove.start = i % perLane * glove.loop / perLane + lane * glove.loop / perLane / 2;
            glove.ticks = 3 + lane % 2;     // one pace a lane, so they never run into each other
            gloves[i] = glove;
        }
    }

    private int left(Glove glove, long now) {
        long steps = now / TICK_MS / glove.ticks + glove.start;
        return (int) (steps % glove.loop) - looks[0].getWidth() / pitch;
    }

    @Override
    protected void onDraw(Canvas canvas) {
        canvas.drawRect(0, 0, getWidth(), getHeight(), board);
        long now = SystemClock.uptimeMillis();
        for (Glove glove : gloves) {
            if (now >= glove.outUntil) {
                canvas.drawBitmap(looks[glove.look], left(glove, now) * pitch, glove.row * pitch, null);
            }
        }
    }

    /** Puts out the glove at a point of this view, if there is one. */
    void tap(float x, float y) {
        long now = SystemClock.uptimeMillis();
        for (Glove glove : gloves) {
            float inX = x - left(glove, now) * pitch, inY = y - glove.row * pitch;
            Bitmap look = looks[glove.look];
            if (inX > 0 && inY > 0 && inX < look.getWidth() && inY < look.getHeight()) {
                glove.outUntil = now + OUT_MS;
                invalidate();
                return;
            }
        }
    }

    private void tick() {
        if (visible) {
            invalidate();
            postDelayed(tick, TICK_MS);
        }
    }

    @Override
    public void onVisibilityAggregated(boolean isVisible) {
        super.onVisibilityAggregated(isVisible);
        visible = isVisible;
        removeCallbacks(tick);
        tick();
    }

    @Override
    protected void onDetachedFromWindow() {
        visible = false;
        removeCallbacks(tick);
        super.onDetachedFromWindow();
    }
}

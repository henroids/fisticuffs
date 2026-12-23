// Modified for Fisticuffs (see NOTICE).
package io.github.fncreborn.android;

import android.app.Activity;
import android.content.Context;
import android.content.res.AssetManager;
import android.content.res.ColorStateList;
import android.graphics.Typeface;
import android.graphics.drawable.Drawable;
import android.graphics.drawable.GradientDrawable;
import android.graphics.drawable.StateListDrawable;
import android.text.TextUtils;
import android.view.Gravity;
import android.view.MotionEvent;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * The look shared by the launcher's screens, a scoreboard: square panels on a
 * board of light bulbs (BulbBoard), a purple strip along the top, labels in a
 * pixel font, values in a dot-matrix font. Whatever has focus gets a mint
 * outline, so D-pad navigation is easy to follow.
 */
final class Ui {
    private Ui() {}

    static final int BACKGROUND = 0xFF060805;
    static final int SURFACE = 0xFF141A10;
    static final int GOLD = 0xFFE9A93F;
    static final int TEXT = 0xFFE6EEC6;
    static final int MUTED = 0xFF8A937A;
    static final int MINT = 0xFFBFF2CC;
    private static final int PANEL = 0xFF0B0F09;
    private static final int LINE = 0xFF2E3524;
    private static final int STRIP = 0xFF5A59A6;
    private static final int ON_STRIP = 0xFFF4F2FF;
    private static final int LAVENDER = 0xFFD9D4F5;
    private static final int WHITE = 0xFFFFFFFF;

    /** Content wider than this is centred; on a handheld in landscape the rows stay readable. */
    private static final int MAX_WIDTH_DP = 800;

    private static boolean fontsLoaded;
    private static Typeface pixelFont = Typeface.MONOSPACE;
    private static Typeface ledFont = Typeface.MONOSPACE;
    private static Typeface textFont = Typeface.DEFAULT;
    private static Typeface boldFont = Typeface.DEFAULT_BOLD;

    static int dp(Context context, float value) {
        return Math.round(value * context.getResources().getDisplayMetrics().density);
    }

    private static void loadFonts(Context context) {
        if (fontsLoaded) {
            return;
        }
        fontsLoaded = true;
        AssetManager assets = context.getApplicationContext().getAssets();
        try {
            pixelFont = Typeface.createFromAsset(assets, "fonts/Silkscreen-Regular.ttf");
            ledFont = Typeface.createFromAsset(assets, "fonts/VT323-Regular.ttf");
            textFont = weight(assets, 400, textFont);
            boldFont = weight(assets, 700, boldFont);
        } catch (RuntimeException e) {
            // The system's fonts stay in use.
        }
    }

    private static Typeface weight(AssetManager assets, int weight, Typeface fallback) {
        Typeface font = new Typeface.Builder(assets, "fonts/SpaceGrotesk.ttf")
                .setFontVariationSettings("'wght' " + weight).build();
        return font != null ? font : fallback;
    }

    private static GradientDrawable shape(Context context, int fill, int line, float lineDp) {
        GradientDrawable shape = new GradientDrawable();
        shape.setColor(fill);
        if (lineDp > 0) {
            shape.setStroke(dp(context, lineDp), line);
        }
        return shape;
    }

    private static Drawable states(Drawable focused, Drawable normal) {
        StateListDrawable states = new StateListDrawable();
        states.addState(new int[] {android.R.attr.state_pressed}, focused);
        states.addState(new int[] {android.R.attr.state_focused}, focused);
        states.addState(new int[] {}, normal);
        return states;
    }

    /** A square panel that gets a mint outline when focused or pressed. */
    private static Drawable panel(Context context, int fill) {
        return states(shape(context, SURFACE, MINT, 3), shape(context, fill, LINE, 2));
    }

    /** The strip, the scrolling column under it and the bulbs behind them. */
    static final class Page {
        final LinearLayout column;
        final ScrollView scroll;
        private final LinearLayout strip;
        private final TextView title;

        private Page(LinearLayout column, ScrollView scroll, LinearLayout strip, TextView title) {
            this.column = column;
            this.scroll = scroll;
            this.strip = strip;
            this.title = title;
        }

        void setTitle(String text) {
            title.setText(text);
        }

        /** A word on the right of the strip that does something. */
        TextView stripButton(Context context, String label, View.OnClickListener action) {
            TextView view = word(context, label, action);
            view.setPadding(dp(context, 12), 0, dp(context, 12), 0);
            view.setBackground(states(shape(context, MINT, 0, 0), shape(context, STRIP, 0, 0)));
            view.setTextColor(new ColorStateList(new int[][] {
                    {android.R.attr.state_pressed}, {android.R.attr.state_focused}, {},
            }, new int[] {BACKGROUND, BACKGROUND, ON_STRIP}));
            strip.addView(view, new LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.MATCH_PARENT));
            return view;
        }
    }

    static Page page(Activity activity, String title) {
        loadFonts(activity);
        activity.getWindow().setStatusBarColor(STRIP);
        activity.getWindow().setNavigationBarColor(BACKGROUND);

        BulbBoard board = new BulbBoard(activity);

        LinearLayout strip = new LinearLayout(activity);
        strip.setBackgroundColor(STRIP);
        strip.setGravity(Gravity.CENTER_VERTICAL);
        strip.setPadding(dp(activity, 16), 0, dp(activity, 8), 0);
        TextView name = pixel(activity, title, 20, ON_STRIP);
        name.setSingleLine(true);
        strip.addView(name, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1));

        LinearLayout column = new LinearLayout(activity);
        column.setOrientation(LinearLayout.VERTICAL);
        int pad = dp(activity, 16);
        column.setPadding(pad, pad, pad, pad);
        int screen = activity.getResources().getDisplayMetrics().widthPixels;
        FrameLayout centre = new FrameLayout(activity);
        centre.addView(column, new FrameLayout.LayoutParams(
                Math.min(screen, dp(activity, MAX_WIDTH_DP)), ViewGroup.LayoutParams.WRAP_CONTENT,
                Gravity.CENTER_HORIZONTAL));
        ScrollView scroll = new ScrollView(activity);
        scroll.setFillViewport(true);
        scroll.addView(centre);
        // Touches that no panel took: the bulbs between them.
        scroll.setOnTouchListener((view, event) -> {
            if (event.getActionMasked() == MotionEvent.ACTION_DOWN) {
                board.tap(event.getX(), event.getY() + strip.getHeight());
            }
            return false;
        });

        LinearLayout screenColumn = new LinearLayout(activity);
        screenColumn.setOrientation(LinearLayout.VERTICAL);
        screenColumn.addView(strip, new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, dp(activity, 46)));
        screenColumn.addView(scroll, new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, 0, 1));
        FrameLayout root = new FrameLayout(activity);
        root.addView(board);
        root.addView(screenColumn);
        activity.setContentView(root);
        return new Page(column, scroll, strip, name);
    }

    /** Several columns in one place, of which one is shown. */
    static final class Pages {
        private final Page page;
        private final List<LinearLayout> columns = new ArrayList<>();
        private final String[] titles;
        private int selected;

        /** The first page is bare, for panels of its own; the others are one panel each. */
        Pages(Activity activity, Page page, String... titles) {
            this.page = page;
            this.titles = titles;
            for (int i = 0; i < titles.length; i++) {
                LinearLayout column = i == 0 ? new LinearLayout(activity)
                        : panel(activity, page.column);
                column.setOrientation(LinearLayout.VERTICAL);
                if (i == 0) {
                    page.column.addView(column, matchWidth());
                }
                columns.add(column);
            }
            select(0);
        }

        LinearLayout get(int index) {
            return columns.get(index);
        }

        int selected() {
            return selected;
        }

        void select(int index) {
            if (index < 0 || index >= columns.size()) {
                return;
            }
            selected = index;
            for (int i = 0; i < columns.size(); i++) {
                columns.get(i).setVisibility(i == index ? View.VISIBLE : View.GONE);
            }
            page.setTitle(titles[index]);
            page.scroll.scrollTo(0, 0);
        }
    }

    private static LinearLayout.LayoutParams matchWidth() {
        return new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
    }

    /** An empty square panel to fill. */
    static LinearLayout panel(Context context, LinearLayout parent) {
        LinearLayout panel = new LinearLayout(context);
        panel.setOrientation(LinearLayout.VERTICAL);
        int pad = dp(context, 14);
        panel.setPadding(pad, pad, pad, pad);
        panel.setBackground(shape(context, PANEL, LINE, 2));
        parent.addView(panel, matchWidth());
        return panel;
    }

    static TextView text(Context context, String value, float sizeSp, int color) {
        loadFonts(context);
        TextView view = new TextView(context);
        view.setText(value);
        view.setTextSize(sizeSp);
        view.setTextColor(color);
        view.setTypeface(textFont);
        return view;
    }

    /** A small word that does something. */
    private static TextView word(Context context, String label, View.OnClickListener action) {
        TextView view = pixel(context, label, 11, TEXT);
        view.setGravity(Gravity.CENTER);
        view.setSingleLine(true);
        view.setFocusable(true);
        view.setClickable(true);
        view.setOnClickListener(action);
        return view;
    }

    /** A title with a small button at its right. */
    static TextView titleWithButton(Context context, LinearLayout parent, String title,
            String label, View.OnClickListener action) {
        LinearLayout line = new LinearLayout(context);
        line.setGravity(Gravity.CENTER_VERTICAL);
        line.addView(title(context, title, 24),
                new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1));
        TextView button = word(context, label, action);
        button.setPadding(dp(context, 10), 0, dp(context, 10), 0);
        button.setMinHeight(dp(context, 40));
        button.setBackground(panel(context, SURFACE));
        line.addView(button);
        parent.addView(line, matchWidth());
        return button;
    }

    static TextView title(Context context, String value, float sizeSp) {
        TextView view = text(context, value, sizeSp, TEXT);
        view.setTypeface(boldFont);
        return view;
    }

    private static TextView pixel(Context context, String value, float sizeSp, int color) {
        TextView view = text(context, value, sizeSp, color);
        usePixelFont(view);
        return view;
    }

    private static void usePixelFont(TextView view) {
        view.setTypeface(pixelFont);
        view.setAllCaps(true);
        view.setLetterSpacing(0.12f);
    }

    /** A heading above a group of rows. */
    static void section(Context context, LinearLayout parent, String title) {
        LinearLayout.LayoutParams params = matchWidth();
        params.topMargin = dp(context, parent.getChildCount() == 0 ? 2 : 22);
        params.bottomMargin = dp(context, 2);
        parent.addView(pixel(context, title, 12, GOLD), params);
    }

    /** Information text on a panel of its own. */
    static TextView card(Context context, LinearLayout parent) {
        TextView view = text(context, "", 15, TEXT);
        int pad = dp(context, 14);
        view.setPadding(pad, pad, pad, pad);
        view.setBackground(shape(context, PANEL, LINE, 2));
        view.setLineSpacing(0, 1.15f);
        LinearLayout.LayoutParams params = matchWidth();
        params.bottomMargin = dp(context, 12);
        parent.addView(view, params);
        return view;
    }

    /** A button for an action; primary ones are mint. */
    static Button button(Context context, LinearLayout parent, String label, boolean primary,
            View.OnClickListener action) {
        Button button = new Button(context);
        loadFonts(context);
        usePixelFont(button);
        button.setText(label);
        button.setTextSize(primary ? 18 : 12);
        button.setTextColor(primary ? BACKGROUND : TEXT);
        button.setStateListAnimator(null);
        button.setBackground(primary
                ? states(shape(context, MINT, WHITE, 4), shape(context, MINT, 0, 0))
                : panel(context, SURFACE));
        button.setMinHeight(dp(context, primary ? 58 : 50));
        button.setOnClickListener(action);
        LinearLayout.LayoutParams params = matchWidth();
        params.topMargin = dp(context, 8);
        parent.addView(button, params);
        return button;
    }

    static Row row(Context context, LinearLayout parent, String label, View.OnClickListener action) {
        Row row = new Row(context, label);
        row.setOnClickListener(action);
        LinearLayout.LayoutParams params = matchWidth();
        params.topMargin = dp(context, 8);
        parent.addView(row, params);
        return row;
    }

    /**
     * A setting: its name on the left, its value on the right and an optional
     * note below. Pressing it (A on a controller) steps to the next value.
     */
    static final class Row extends LinearLayout {
        private final TextView value;
        private final TextView note;

        Row(Context context, String label) {
            super(context);
            setOrientation(VERTICAL);
            setFocusable(true);
            setClickable(true);
            setBackground(panel(context, SURFACE));
            int pad = dp(context, 14);
            setPadding(pad, dp(context, 8), pad, dp(context, 8));
            setMinimumHeight(dp(context, 50));
            setGravity(Gravity.CENTER_VERTICAL);

            LinearLayout line = new LinearLayout(context);
            line.setOrientation(HORIZONTAL);
            line.setGravity(Gravity.CENTER_VERTICAL);
            line.addView(text(context, label, 16, TEXT),
                    new LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1));
            value = text(context, "", 24, MINT);
            value.setTypeface(ledFont);
            value.setGravity(Gravity.END);
            LayoutParams valueParams = new LayoutParams(
                    ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT);
            valueParams.leftMargin = dp(context, 12);
            line.addView(value, valueParams);
            addView(line);

            note = text(context, "", 13, MUTED);
            note.setVisibility(GONE);
            addView(note);
        }

        void set(String newValue) {
            set(newValue, null);
        }

        void set(String newValue, String newNote) {
            value.setText(newValue);
            note.setText(newNote != null ? newNote : "");
            note.setVisibility(newNote != null ? VISIBLE : GONE);
        }

        @Override
        public void setEnabled(boolean enabled) {
            super.setEnabled(enabled);
            setAlpha(enabled ? 1f : 0.45f);
        }
    }

    /** Home's scoreboard: one line of cells that share its width. */
    static LinearLayout cells(Context context, LinearLayout parent) {
        LinearLayout line = new LinearLayout(context);
        LinearLayout.LayoutParams params = matchWidth();
        params.bottomMargin = dp(context, 12);
        parent.addView(line, params);
        return line;
    }

    /** The numbers over the game: a small scoreboard that lets some of the picture through. */
    static final class Stats extends LinearLayout {
        private final Map<String, TextView> values = new HashMap<>();

        Stats(Context context) {
            super(context);
            loadFonts(context);
        }

        void set(String label, String text) {
            values.computeIfAbsent(label, this::add).setText(text);
        }

        private TextView add(String label) {
            Context context = getContext();
            LinearLayout cell = new LinearLayout(context);
            cell.setOrientation(VERTICAL);
            cell.setGravity(Gravity.CENTER_HORIZONTAL);
            cell.setBackground(shape(context, PANEL & 0xFFFFFF | 0xD0000000, LINE, 1));
            cell.setPadding(dp(context, 7), dp(context, 3), dp(context, 7), dp(context, 1));
            // Wide enough that the row does not jump when a number gets longer.
            cell.setMinimumWidth(dp(context, 46));
            TextView name = pixel(context, label, 7, MUTED);
            name.setIncludeFontPadding(false);
            // The pixel font leaves room after its last letter only.
            name.setPadding(dp(context, 1), 0, 0, 0);
            cell.addView(name, wrapContent());
            TextView value = text(context, "", 22, getChildCount() % 2 == 0 ? MINT : LAVENDER);
            value.setTypeface(ledFont);
            value.setIncludeFontPadding(false);
            cell.addView(value, wrapContent());
            LayoutParams params = wrapContent();
            params.leftMargin = getChildCount() > 0 ? dp(context, 3) : 0;
            addView(cell, params);
            return value;
        }

        // Without it a column makes its texts as wide as itself, with the letters at the left.
        private static LayoutParams wrapContent() {
            return new LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT,
                    ViewGroup.LayoutParams.WRAP_CONTENT);
        }
    }

    /** One number of the scoreboard: a small label above, the value in lights below. */
    static final class Cell extends LinearLayout {
        private final String label;
        private final TextView value;

        Cell(Context context, LinearLayout line, String label, OnClickListener action) {
            super(context);
            this.label = label;
            setOrientation(VERTICAL);
            setGravity(Gravity.CENTER);
            setFocusable(true);
            setClickable(true);
            setBackground(panel(context, PANEL));
            setPadding(dp(context, 6), dp(context, 12), dp(context, 6), dp(context, 8));
            TextView name = pixel(context, label, 10, MUTED);
            name.setGravity(Gravity.CENTER);
            name.setSingleLine(true);
            addView(name);
            value = text(context, "", 34, line.getChildCount() % 2 == 0 ? MINT : LAVENDER);
            value.setTypeface(ledFont);
            value.setGravity(Gravity.CENTER);
            value.setSingleLine(true);
            value.setEllipsize(TextUtils.TruncateAt.END);
            addView(value, new LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, dp(context, 46)));
            setOnClickListener(action);
            LayoutParams params = new LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1);
            if (line.getChildCount() > 0) {
                params.leftMargin = dp(context, 8);
            }
            line.addView(this, params);
        }

        void set(String text) {
            value.setText(text);
            value.setTextSize(text.length() <= 6 ? 34 : 26);
            setContentDescription(label + ": " + text);
        }

        @Override
        public void setEnabled(boolean enabled) {
            super.setEnabled(enabled);
            setAlpha(enabled ? 1f : 0.45f);
        }
    }
}

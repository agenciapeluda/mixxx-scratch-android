package org.mixxx;

// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.33.28: sideways, Android opens the keyboard full screen (a grey box
// with "Listo" over the whole app) unless the text field asks it not to. Qt 6
// builds that request from its own m_imeOptions field and has no switch for it
// (the QT_ANDROID_NO_FULLSCREEN_KEYBOARD of 1.33.8 is not read by this Qt), so
// the flags are added to that field here:
// - when a Qt text field gets the focus: before the keyboard reads the
//   request, so it opens without the full screen box;
// - on every layout while it has the focus: Qt writes the field again each
//   time a search is tapped; if it lost the flags the keyboard is asked to
//   read the request again.
// Only reflection on Qt's own field; if this Qt has no such field it does
// nothing.
// [AI-generated text, Claude (Anthropic) — end]

import android.app.Activity;
import android.content.Context;
import android.util.Log;
import android.view.View;
import android.view.ViewTreeObserver;
import android.view.inputmethod.EditorInfo;
import android.view.inputmethod.InputMethodManager;
import java.lang.reflect.Field;

final class NoFullscreenKeyboard {
    private static final String TAG = "Cutlab";
    private static final int FLAGS = EditorInfo.IME_FLAG_NO_FULLSCREEN | EditorInfo.IME_FLAG_NO_EXTRACT_UI;
    private static View sEditText;

    private NoFullscreenKeyboard() {}

    private static boolean isQtEditText(View v) {
        return v != null && v.getClass().getName().endsWith(".QtEditText");
    }

    private static Field field(Object o, String name) throws NoSuchFieldException {
        for (Class<?> c = o.getClass(); c != null; c = c.getSuperclass()) {
            try {
                Field f = c.getDeclaredField(name);
                f.setAccessible(true);
                return f;
            } catch (NoSuchFieldException e) {
                // look in the parent class
            }
        }
        throw new NoSuchFieldException(name);
    }

    // Adds the flags; true when they were missing
    private static boolean patch(View v) {
        try {
            Field ime = field(v, "m_imeOptions");
            int options = ime.getInt(v);
            if ((options & FLAGS) == FLAGS) {
                return false;
            }
            ime.setInt(v, options | FLAGS);
            try {
                field(v, "m_optionsChanged").setBoolean(v, true);
            } catch (NoSuchFieldException e) {
                // older Qt: nothing to mark
            }
            return true;
        } catch (Exception e) {
            Log.w(TAG, "keyboard without full screen: not possible with this Qt", e);
            return false;
        }
    }

    static void install(final Activity activity) {
        final View root = activity.getWindow().getDecorView();
        final ViewTreeObserver observer = root.getViewTreeObserver();
        observer.addOnGlobalFocusChangeListener((oldFocus, newFocus) -> {
            if (isQtEditText(newFocus)) {
                sEditText = newFocus;
                patch(newFocus);
            }
        });
        observer.addOnGlobalLayoutListener(() -> {
            final View v = sEditText;
            if (v != null && v.hasFocus() && patch(v)) {
                InputMethodManager imm = (InputMethodManager) activity.getSystemService(Context.INPUT_METHOD_SERVICE);
                if (imm != null) {
                    imm.restartInput(v);
                }
            }
        });
    }
}

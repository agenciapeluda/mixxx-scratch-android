package org.mixxx;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.content.pm.ActivityInfo;
import android.hardware.usb.UsbManager;
import android.os.Build;
import android.os.Bundle;
import android.os.PowerManager;
import android.os.Process;
import android.view.Display;
import android.view.WindowManager;
import androidx.core.view.WindowCompat;
import androidx.core.view.WindowInsetsCompat;
import androidx.core.view.WindowInsetsControllerCompat;
import org.qtproject.qt.android.QtActivityBase;

public class MainActivity extends QtActivityBase {
    private final BroadcastReceiver mUsbHotplugReceiver = new BroadcastReceiver() {
        @Override
        public void onReceive(Context context, Intent intent) {
            UsbPermission.notifyDevicesChanged();
        }
    };

    // Cutlab: the screen at its highest refresh rate while the app is open
    // (120 Hz on most phones), 60 Hz in battery saver. Phones with an
    // adaptive rate (Samsung and others) otherwise change it on their own
    // while a track plays, and the waveforms judder.
    private final BroadcastReceiver mPowerSaveReceiver = new BroadcastReceiver() {
        @Override
        public void onReceive(Context context, Intent intent) {
            applyRefreshRate();
        }
    };

    private void applyRefreshRate() {
        try {
            final Display display = getWindow().getDecorView().getDisplay() != null
                    ? getWindow().getDecorView().getDisplay()
                    : getWindowManager().getDefaultDisplay();
            if (display == null) {
                return;
            }
                        final Display.Mode current = display.getMode();
            Display.Mode best = null;
            for (Display.Mode mode : display.getSupportedModes()) {
                if (mode.getPhysicalWidth() != current.getPhysicalWidth()
                        || mode.getPhysicalHeight() != current.getPhysicalHeight()) {
                    continue;
                }
                final float rate = mode.getRefreshRate();
                // Cutlab: always the mode closest to 60 Hz. At 120 Hz the
                // render thread took 80-95 % of a core while a track played
                // and left less room for the audio engine
                if (best == null || Math.abs(rate - 60f) < Math.abs(best.getRefreshRate() - 60f)) {
                    best = mode;
                }
            }
            if (best == null) {
                return;
            }
            WindowManager.LayoutParams lp = getWindow().getAttributes();
            if (lp.preferredDisplayModeId != best.getModeId()
                    || lp.preferredRefreshRate != best.getRefreshRate()) {
                lp.preferredDisplayModeId = best.getModeId();
                lp.preferredRefreshRate = best.getRefreshRate();
                getWindow().setAttributes(lp);
            }
        } catch (RuntimeException e) {
            // Keep the system's choice
        }
    }

    @Override
    public void onResume() {
        super.onResume();
        applyRefreshRate();
    }

    @Override
    public void onCreate(Bundle savedInstanceState) {
        // [AI-generated text, Claude (Anthropic) — start]
        // Cutlab 1.33.8: a phone stays sideways (it turns 180° but never
        // upright: with the cables of the controller and the turntables
        // plugged in, upright is not practical). A tablet (smallest width
        // 600 dp or more) keeps turning freely, as the manifest says
        // (fullUser), and has its upright screen.
        // [AI-generated text, Claude (Anthropic) — end]
        if (getResources().getConfiguration().smallestScreenWidthDp < 600) {
            setRequestedOrientation(ActivityInfo.SCREEN_ORIENTATION_SENSOR_LANDSCAPE);
        }
        // [AI-generated text, Claude (Anthropic) — start]
        // Cutlab 1.33.8: sideways, Android opened the keyboard full screen (a
        // white box with "Listo") and it covered the whole app while typing a
        // search. Qt asks the keyboard for no full screen when this variable
        // is set (read by QtEditText each time a text field gets the
        // keyboard), so the keyboard takes only its part of the screen and
        // the app stays visible above it, like Spotify or Chrome. It is set
        // before Qt starts, for every text field of the app.
        // [AI-generated text, Claude (Anthropic) — end]
        try {
            android.system.Os.setenv("QT_ANDROID_NO_FULLSCREEN_KEYBOARD", "1", true);
        } catch (android.system.ErrnoException e) {
            android.util.Log.w("Cutlab", "could not ask for a keyboard without full screen", e);
        }
        super.onCreate(savedInstanceState);
        // 1.33.28: the keyboard never full screen sideways (AI-generated, Claude)
        NoFullscreenKeyboard.install(this);

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            getWindow().setPreferMinimalPostProcessing(true);
        }

        // Disable drawing over cutout - isn't working
        WindowManager.LayoutParams lp = this.getWindow().getAttributes();
        lp.layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_NEVER;
        this.getWindow().setAttributes(lp);

        // Disable system and navigation bar to prevent accidental back or app switch
        WindowInsetsControllerCompat windowInsetsController =
            WindowCompat.getInsetsController(getWindow(), getWindow().getDecorView());
        windowInsetsController.setSystemBarsBehavior(
            WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE);
        windowInsetsController.hide(WindowInsetsCompat.Type.navigationBars());

        Process.setThreadPriority(Process.THREAD_PRIORITY_URGENT_DISPLAY);

        // USB_DEVICE_ATTACHED is only delivered to the activity through
        // onNewIntent, but USB_DEVICE_DETACHED needs a receiver. Both are
        // protected system broadcasts, which also reach receivers that other
        // apps can't send to.
        IntentFilter usbFilter = new IntentFilter();
        usbFilter.addAction(UsbManager.ACTION_USB_DEVICE_ATTACHED);
        usbFilter.addAction(UsbManager.ACTION_USB_DEVICE_DETACHED);
        registerReceiver(mUsbHotplugReceiver, usbFilter, Context.RECEIVER_NOT_EXPORTED);

        MidiHelper.init(this);
        // 1.33.48: Bluetooth MIDI controllers remembered from before (AI-generated, Claude)
        BleMidi.init(this);

        registerReceiver(mPowerSaveReceiver,
                new IntentFilter(PowerManager.ACTION_POWER_SAVE_MODE_CHANGED),
                Context.RECEIVER_NOT_EXPORTED);
        applyRefreshRate();
    }

    /// Saves the settings and the loaded tracks on the main thread of Mixxx,
    /// waits for it at most a few seconds
    private static native void saveBeforeExit();

    @Override
    public void onDestroy() {
        try {
            unregisterReceiver(mUsbHotplugReceiver);
        } catch (IllegalArgumentException e) {
            // Receiver was not registered
        }
        try {
            unregisterReceiver(mPowerSaveReceiver);
        } catch (IllegalArgumentException e) {
            // Receiver was not registered
        }
        if (isFinishing()) {
            // Cutlab 1.32.0: Do Not Disturb and the audio focus of the show
            // mode back as they were
            ShowMode.release(this);
            // Qt ends the process with System.exit() while the threads of
            // Mixxx and Android are still running, which crashes in them at
            // times (e.g. in Android's hwui threads). Save what Mixxx has to
            // keep and end the process at once instead.
            try {
                saveBeforeExit();
            } catch (UnsatisfiedLinkError e) {
                // The native library isn't loaded (yet)
            }
            Process.killProcess(Process.myPid());
        }
        super.onDestroy();
    }

    @Override
    protected void onNewIntent(android.content.Intent intent) {
        super.onNewIntent(intent);
        setIntent(intent);
        if (UsbManager.ACTION_USB_DEVICE_ATTACHED.equals(intent.getAction())) {
            UsbPermission.notifyDevicesChanged();
        }
    }
}

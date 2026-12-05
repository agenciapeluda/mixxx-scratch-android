package org.mixxx;

// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.33.48: MIDI controllers over Bluetooth (BLE MIDI).
//
// Android does not connect BLE MIDI devices by itself: an app has to find
// them and open them with MidiManager.openBluetoothDevice(). Once open, the
// device is listed by MidiManager like any other MIDI device, so the rest of
// the app (MidiHelper, the controller list, the mappings) takes it with no
// change. This class only finds, opens, remembers and reopens them.
//
// - Nothing runs until the user taps BUSCAR, and the Bluetooth permissions
//   are asked then (none at start).
// - The connected ones are remembered and opened again when the app starts
//   (only if the permission was given) and when the link drops, every 15 s
//   while the app is open.
// - "Olvidar" closes it and stops reopening it.
// - Everything runs on the main looper; the state is read by the screen as
//   a JSON string (state()).
// [AI-generated text, Claude (Anthropic) — end]

import android.Manifest;
import android.annotation.SuppressLint;
import android.app.Activity;
import android.bluetooth.BluetoothAdapter;
import android.bluetooth.BluetoothDevice;
import android.bluetooth.BluetoothManager;
import android.bluetooth.le.BluetoothLeScanner;
import android.bluetooth.le.ScanCallback;
import android.bluetooth.le.ScanFilter;
import android.bluetooth.le.ScanResult;
import android.bluetooth.le.ScanSettings;
import android.content.Context;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.media.midi.MidiDevice;
import android.media.midi.MidiDeviceInfo;
import android.media.midi.MidiManager;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.os.ParcelUuid;
import android.util.Log;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

// The permissions are checked before every call that needs them
@SuppressLint("MissingPermission")
public class BleMidi {
    private static final String TAG = "CutlabBleMidi";
    private static final ParcelUuid MIDI_SERVICE =
            ParcelUuid.fromString("03B80E5A-EDE8-4B33-A751-6CE34EC4C700");
    private static final String PREFS = "cutlab_ble_midi";
    private static final String KEY_SAVED = "saved";
    private static final int PERMISSION_REQUEST = 4711;
    private static final long SCAN_MS = 12000;
    private static final long RETRY_MS = 15000;
    private static final long OPEN_TIMEOUT_MS = 20000;

    private static final Handler sHandler = new Handler(Looper.getMainLooper());
    // address -> name, in the order they were found
    private static final Map<String, String> sFound = new LinkedHashMap<>();
    private static final Map<String, MidiDevice> sOpen = new HashMap<>();
    private static final Map<String, Long> sOpening = new HashMap<>();
    private static Context sContext = null;
    private static boolean sScanning = false;
    private static boolean sRetrying = false;
    private static boolean sCallbackRegistered = false;
    private static String sError = "";
    private static ScanCallback sScanCallback = null;

    // ---- permissions ----

    private static String[] neededPermissions() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            return new String[] {
                    Manifest.permission.BLUETOOTH_SCAN, Manifest.permission.BLUETOOTH_CONNECT};
        }
        return new String[] {Manifest.permission.ACCESS_FINE_LOCATION};
    }

    private static boolean hasPermissions(Context context) {
        for (String permission : neededPermissions()) {
            if (context.checkSelfPermission(permission) != PackageManager.PERMISSION_GRANTED) {
                return false;
            }
        }
        return true;
    }

    private static boolean hasConnectPermission(Context context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            return context.checkSelfPermission(Manifest.permission.BLUETOOTH_CONNECT)
                    == PackageManager.PERMISSION_GRANTED;
        }
        return true;
    }

    private static BluetoothAdapter adapter(Context context) {
        BluetoothManager manager =
                (BluetoothManager) context.getSystemService(Context.BLUETOOTH_SERVICE);
        return manager == null ? null : manager.getAdapter();
    }

    private static MidiManager midiManager(Context context) {
        if (!context.getPackageManager().hasSystemFeature(PackageManager.FEATURE_MIDI)
                || !context.getPackageManager().hasSystemFeature(
                        PackageManager.FEATURE_BLUETOOTH_LE)) {
            return null;
        }
        return (MidiManager) context.getSystemService(Context.MIDI_SERVICE);
    }

    // ---- remembered devices ----

    private static Set<String> saved(Context context) {
        SharedPreferences prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
        return new HashSet<>(prefs.getStringSet(KEY_SAVED, new HashSet<>()));
    }

    private static String savedName(Context context, String address) {
        return context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .getString("name:" + address, address);
    }

    private static void remember(Context context, String address, String name) {
        Set<String> set = saved(context);
        set.add(address);
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .edit()
                .putStringSet(KEY_SAVED, set)
                .putString("name:" + address, name)
                .apply();
    }

    private static void unremember(Context context, String address) {
        Set<String> set = saved(context);
        set.remove(address);
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .edit()
                .putStringSet(KEY_SAVED, set)
                .remove("name:" + address)
                .apply();
    }

    // ---- public: called from the app ----

    /// At start (MainActivity): reopens the remembered controllers a few
    /// seconds in, only if the permission was already given. Asks nothing.
    public static void init(Context context) {
        sContext = context.getApplicationContext();
        sHandler.postDelayed(() -> {
            try {
                if (!saved(sContext).isEmpty() && hasConnectPermission(sContext)) {
                    registerRemovedCallback();
                    reopenSaved();
                    scheduleRetry();
                }
            } catch (Throwable t) {
                Log.w(TAG, "reopen at start failed", t);
            }
        }, 4000);
    }

    /// BUSCAR: asks for the permissions if needed, then looks for BLE MIDI
    /// devices for a few seconds.
    public static void scan(Context context) {
        sHandler.post(() -> {
            try {
                startScan(context);
            } catch (Throwable t) {
                Log.w(TAG, "scan failed", t);
                sError = "No se pudo buscar por Bluetooth";
                sScanning = false;
            }
        });
    }

    public static void connect(Context context, String address) {
        sHandler.post(() -> {
            try {
                if (sContext == null) {
                    sContext = context.getApplicationContext();
                }
                String name;
                synchronized (BleMidi.class) {
                    name = sFound.get(address);
                }
                if (name == null) {
                    name = savedName(sContext, address);
                }
                remember(sContext, address, name);
                registerRemovedCallback();
                open(address);
                scheduleRetry();
            } catch (Throwable t) {
                Log.w(TAG, "connect failed", t);
                sError = "No se pudo conectar";
            }
        });
    }

    public static void forget(Context context, String address) {
        sHandler.post(() -> {
            try {
                if (sContext == null) {
                    sContext = context.getApplicationContext();
                }
                unremember(sContext, address);
                MidiDevice device;
                synchronized (BleMidi.class) {
                    sOpening.remove(address);
                    device = sOpen.remove(address);
                }
                if (device != null) {
                    device.close();
                }
            } catch (Throwable t) {
                Log.w(TAG, "forget failed", t);
            }
        });
    }

    /// What the screen shows, as JSON: scanning, error, available, and the
    /// devices with their status (connected, connecting, saved, found).
    public static synchronized String state(Context context) {
        if (sContext == null) {
            sContext = context.getApplicationContext();
        }
        StringBuilder out = new StringBuilder();
        out.append("{\"scanning\":").append(sScanning);
        out.append(",\"available\":").append(midiManager(sContext) != null);
        out.append(",\"error\":\"").append(escape(sError)).append("\"");
        out.append(",\"devices\":[");
        List<String> addresses = new ArrayList<>();
        Set<String> remembered = saved(sContext);
        addresses.addAll(remembered);
        for (String address : sFound.keySet()) {
            if (!addresses.contains(address)) {
                addresses.add(address);
            }
        }
        boolean first = true;
        for (String address : addresses) {
            String status;
            if (sOpen.containsKey(address)) {
                status = "connected";
            } else if (sOpening.containsKey(address)) {
                status = "connecting";
            } else if (remembered.contains(address)) {
                status = "saved";
            } else {
                status = "found";
            }
            String name = sFound.containsKey(address) ? sFound.get(address)
                                                      : savedName(sContext, address);
            if (!first) {
                out.append(",");
            }
            first = false;
            out.append("{\"address\":\"").append(escape(address)).append("\"");
            out.append(",\"name\":\"").append(escape(name)).append("\"");
            out.append(",\"status\":\"").append(status).append("\"}");
        }
        out.append("]}");
        return out.toString();
    }

    // ---- inside ----

    private static String escape(String value) {
        if (value == null) {
            return "";
        }
        StringBuilder out = new StringBuilder();
        for (char c : value.toCharArray()) {
            if (c == '"' || c == '\\') {
                out.append('\\').append(c);
            } else if (c < 0x20) {
                out.append(' ');
            } else {
                out.append(c);
            }
        }
        return out.toString();
    }

    private static void startScan(Context context) {
        if (sContext == null) {
            sContext = context.getApplicationContext();
        }
        sError = "";
        if (midiManager(sContext) == null) {
            sError = "Este equipo no tiene MIDI por Bluetooth";
            return;
        }
        if (!hasPermissions(sContext)) {
            if (context instanceof Activity) {
                ((Activity) context).requestPermissions(neededPermissions(), PERMISSION_REQUEST);
                sError = "Dale permiso de Bluetooth y tocá BUSCAR otra vez";
            } else {
                sError = "Falta el permiso de Bluetooth";
            }
            return;
        }
        BluetoothAdapter bluetooth = adapter(sContext);
        if (bluetooth == null || !bluetooth.isEnabled()) {
            sError = "Prendé el Bluetooth del celu";
            return;
        }
        BluetoothLeScanner scanner = bluetooth.getBluetoothLeScanner();
        if (scanner == null) {
            sError = "Prendé el Bluetooth del celu";
            return;
        }
        if (sScanning) {
            return;
        }
        synchronized (BleMidi.class) {
            sFound.clear();
        }
        sScanCallback = new ScanCallback() {
            @Override
            public void onScanResult(int callbackType, ScanResult result) {
                add(result);
            }

            @Override
            public void onBatchScanResults(List<ScanResult> results) {
                for (ScanResult result : results) {
                    add(result);
                }
            }

            @Override
            public void onScanFailed(int errorCode) {
                Log.w(TAG, "scan failed: " + errorCode);
                sError = "No se pudo buscar por Bluetooth";
                sScanning = false;
            }

            private void add(ScanResult result) {
                BluetoothDevice device = result.getDevice();
                if (device == null) {
                    return;
                }
                String name = null;
                try {
                    name = device.getName();
                } catch (SecurityException e) {
                    // no connect permission: the name from the advertisement
                }
                if ((name == null || name.isEmpty()) && result.getScanRecord() != null) {
                    name = result.getScanRecord().getDeviceName();
                }
                if (name == null || name.isEmpty()) {
                    name = "MIDI Bluetooth " + device.getAddress();
                }
                synchronized (BleMidi.class) {
                    sFound.put(device.getAddress(), name);
                }
            }
        };
        List<ScanFilter> filters = new ArrayList<>();
        filters.add(new ScanFilter.Builder().setServiceUuid(MIDI_SERVICE).build());
        ScanSettings settings =
                new ScanSettings.Builder().setScanMode(ScanSettings.SCAN_MODE_LOW_LATENCY).build();
        scanner.startScan(filters, settings, sScanCallback);
        sScanning = true;
        final ScanCallback callback = sScanCallback;
        sHandler.postDelayed(() -> {
            try {
                scanner.stopScan(callback);
            } catch (Throwable t) {
                Log.w(TAG, "stop scan failed", t);
            }
            sScanning = false;
        }, SCAN_MS);
    }

    private static void open(String address) {
        Long since;
        synchronized (BleMidi.class) {
            if (sContext == null || sOpen.containsKey(address)) {
                return;
            }
            since = sOpening.get(address);
        }
        if (since != null && System.currentTimeMillis() - since < OPEN_TIMEOUT_MS) {
            return;
        }
        MidiManager manager = midiManager(sContext);
        BluetoothAdapter bluetooth = adapter(sContext);
        if (manager == null || bluetooth == null || !bluetooth.isEnabled()
                || !hasConnectPermission(sContext)) {
            return;
        }
        BluetoothDevice device;
        try {
            device = bluetooth.getRemoteDevice(address);
        } catch (IllegalArgumentException e) {
            return;
        }
        synchronized (BleMidi.class) {
            sOpening.put(address, System.currentTimeMillis());
        }
        manager.openBluetoothDevice(device, opened -> {
            synchronized (BleMidi.class) {
                sOpening.remove(address);
            }
            if (opened == null) {
                Log.i(TAG, "could not open " + address);
                return;
            }
            if (!saved(sContext).contains(address)) {
                // forgotten while it was opening
                try {
                    opened.close();
                } catch (Throwable t) {
                    Log.w(TAG, "close failed", t);
                }
                return;
            }
            Log.i(TAG, "opened " + address);
            synchronized (BleMidi.class) {
                sOpen.put(address, opened);
            }
            sError = "";
        }, sHandler);
    }

    private static void reopenSaved() {
        if (sContext == null) {
            return;
        }
        for (String address : saved(sContext)) {
            open(address);
        }
    }

    // While something is remembered, the ones that dropped are opened again
    private static void scheduleRetry() {
        if (sRetrying) {
            return;
        }
        sRetrying = true;
        sHandler.postDelayed(new Runnable() {
            @Override
            public void run() {
                try {
                    if (sContext == null || saved(sContext).isEmpty()) {
                        sRetrying = false;
                        return;
                    }
                    reopenSaved();
                } catch (Throwable t) {
                    Log.w(TAG, "retry failed", t);
                }
                sHandler.postDelayed(this, RETRY_MS);
            }
        }, RETRY_MS);
    }

    // A Bluetooth controller that went away (turned off, out of range) is
    // closed here so the retry can open it again
    private static void registerRemovedCallback() {
        if (sCallbackRegistered || sContext == null) {
            return;
        }
        MidiManager manager = midiManager(sContext);
        if (manager == null) {
            return;
        }
        sCallbackRegistered = true;
        manager.registerDeviceCallback(new MidiManager.DeviceCallback() {
            @Override
            public void onDeviceRemoved(MidiDeviceInfo info) {
                if (info.getType() != MidiDeviceInfo.TYPE_BLUETOOTH) {
                    return;
                }
                Bundle properties = info.getProperties();
                Object device = properties == null ? null
                        : properties.getParcelable(MidiDeviceInfo.PROPERTY_BLUETOOTH_DEVICE);
                if (!(device instanceof BluetoothDevice)) {
                    return;
                }
                String address = ((BluetoothDevice) device).getAddress();
                MidiDevice open;
                synchronized (BleMidi.class) {
                    open = sOpen.remove(address);
                }
                if (open != null) {
                    try {
                        open.close();
                    } catch (Throwable t) {
                        Log.w(TAG, "close failed", t);
                    }
                }
            }
        }, sHandler);
    }
}

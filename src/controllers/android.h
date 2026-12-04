#pragma once

#include <functional>
#include <vector>

struct libusb_context;

namespace mixxx {
namespace android {

const QJniObject& getIntent();
bool waitForPermission(const QJniObject& device);
void usbDeviceAccessResult(QJniObject device, bool granted);

/// Registers a function called when a USB or MIDI device is plugged in or
/// out. It is invoked from Java and USB threads. Returns an id for
/// removeDevicesChangedListener().
int addDevicesChangedListener(std::function<void()> callback);
void removeDevicesChangedListener(int id);
void notifyDevicesChanged();
/// Cutlab 1.33.6: a USB device went away while it was working (the engine may
/// have lost its clock). The listeners of the sound manager set the audio up
/// again at once instead of waiting for the plug-in debounce.
void notifyDeviceRemoved();
/// True once after notifyDeviceRemoved(); read by the listeners
bool takeDeviceRemoved();

/// What has to be saved before the process ends, called on the main thread
/// when the activity closes (see MainActivity.onDestroy()). Empty to unset.
void setSaveBeforeExit(std::function<void()> save);
// [AI-generated text, Claude (Anthropic) — start]
/// Cutlab 1.33.45: what the buttons of the player notification
/// (org.mixxx.NowPlayingService) do, 1 play/pause, 2 next. Called on the
/// main thread.
void setNowPlayingCommand(std::function<void(int)> command);
void nowPlayingCommand(int command);
// [AI-generated text, Claude (Anthropic) — end]
/// Cutlab 1.32.0: saves what saveBeforeExit() saves, from the main thread,
/// and restarts the app cleanly (org.mixxx.Restarter)
void restartApp();

extern std::mutex s_androidLock;
extern std::condition_variable s_grantingWaitCond;
extern std::vector<std::pair<QJniObject, bool>> s_grantingResult;
extern QJniObject s_intent;
extern QJniObject s_usbManager;

} // namespace android
} // namespace mixxx

#include "soundio/soundmanagerandroid.h"

#include <algorithm>

#include <QCoreApplication>
#include <QJniObject>
#include <QTimer>

#include "control/controlobject.h"
#include "controllers/android.h"
#include "moc_soundmanagerandroid.cpp"
#include "soundio/portaudioenumerator.h"
#include "soundio/soundmanager.h"
#ifdef __ANDROID_USB_AUDIO__
#include "soundio/androidusbaudiodevice.h"
#include "soundio/sounddeviceandroidusb.h"
#endif

const ConfigKey SoundManagerAndroid::kUsbDirectModeKey =
        ConfigKey(QStringLiteral("[Soundcard]"), QStringLiteral("AndroidUsbDirectMode"));
const ConfigKey SoundManagerAndroid::kAutoRouteControllerKey =
        ConfigKey(QStringLiteral("[Soundcard]"), QStringLiteral("AndroidAutoRouteController"));

namespace {

bool isConfiguredOutput(const SoundManagerConfig& config, const SoundDevicePointer& pDevice) {
    return config.getOutputs().contains(pDevice->getDeviceId());
}

} // namespace

SoundManagerAndroid::SoundManagerAndroid(SoundManager* pSoundManager)
        : QObject(pSoundManager),
          m_pSoundManager(pSoundManager) {
    SoundManagerConfig& config = m_pSoundManager->m_config;
    if (config.getOutputs().isEmpty()) {
        config.loadDefaults(m_pSoundManager,
                SoundManagerConfig::API | SoundManagerConfig::DEVICES |
                        SoundManagerConfig::OTHER);
        config.writeToDisk();
    }

#ifdef __ANDROID_USB_AUDIO__
    // USB sound cards driven by Mixxx can be plugged in and out at any time
    m_pUsbTimer = new QTimer(this);
    m_pUsbTimer->setSingleShot(true);
    m_pUsbTimer->setInterval(1000);
    connect(m_pUsbTimer,
            &QTimer::timeout,
            this,
            &SoundManagerAndroid::slotUsbDevicesChanged);
    m_usbListenerId = mixxx::android::addDevicesChangedListener([this]() {
        // Cutlab 1.33.6: a card pulled out (the clock of the engine may be
        // gone) is handled right away; a plug-in waits a second for the
        // device to settle, and further events don't push that wait back
        const bool removed = mixxx::android::takeDeviceRemoved();
        QMetaObject::invokeMethod(
                this,
                [this, removed]() {
                    if (removed) {
                        m_pUsbTimer->start(50);
                    } else if (!m_pUsbTimer->isActive()) {
                        m_pUsbTimer->start(1000);
                    }
                },
                Qt::QueuedConnection);
    });
#endif
}

SoundManagerAndroid::~SoundManagerAndroid() {
#ifdef __ANDROID_USB_AUDIO__
    mixxx::android::removeDevicesChangedListener(m_usbListenerId);
#endif
}

void SoundManagerAndroid::slotUsbDevicesChanged() {
#ifdef __ANDROID_USB_AUDIO__
    auto* pEnumerator = dynamic_cast<PortAudioEnumerator*>(m_pSoundManager->m_pEnumerator.get());
    if (!pEnumerator) {
        return;
    }
    std::vector<SoundDevicePointer> removed;
    if (pEnumerator->refreshAndroidUsbDevices(&removed, false)) {
        qInfo() << "USB sound cards changed, reconfiguring the audio devices";
    } else if (pEnumerator->androidUsbOutputFailed()) {
        qWarning() << "The output of a USB sound card stopped, setting the audio devices up again";
    } else {
        return;
    }
    for (const auto& pDevice : removed) {
        if (pDevice->isOpen()) {
            pDevice->close();
        }
    }
    const bool sleepAfterClosing = false;
    m_pSoundManager->closeDevices(sleepAfterClosing);
    m_pSoundManager->setupDevices();
    emit m_pSoundManager->devicesUpdated();
#endif
}

// Cutlab: the vinyl control inputs survive sound cards that show up late.
// The configuration file drops the devices it doesn't find when it is read,
// and USB sound cards driven by Mixxx appear a moment after the start, so
// the input of the turntables was lost on every start. Each input is also
// kept as "[Cutlab] vinyl_input_N" (device name|first channel) and put back
// when its device is there again.
// Two outputs on the same channels of a device make the whole setup fail
// ("Two outputs cannot share channels"), and with it the vinyl inputs. It
// happens when the headphones stay on the phone speaker together with the
// main output. Keep the main output and drop the outputs that clash.
void SoundManagerAndroid::removeClashingOutputs() {
    SoundManagerConfig& config = m_pSoundManager->m_config;
    auto& outputs = config.getOutputsRef();
    QList<QPair<SoundDeviceId, AudioOutput>> ordered;
    for (auto it = outputs.cbegin(); it != outputs.cend(); ++it) {
        if (it.value().getType() == AudioPathType::Main) {
            ordered.prepend(qMakePair(it.key(), it.value()));
        } else {
            ordered.append(qMakePair(it.key(), it.value()));
        }
    }
    QList<QPair<SoundDeviceId, AudioOutput>> kept;
    bool dropped = false;
    for (const auto& candidate : std::as_const(ordered)) {
        bool clashes = false;
        for (const auto& existing : std::as_const(kept)) {
            if (existing.first == candidate.first &&
                    existing.second.getChannelGroup().clashesWith(
                            candidate.second.getChannelGroup())) {
                clashes = true;
                break;
            }
        }
        if (clashes) {
            dropped = true;
            qWarning() << "Dropping output" << AudioPath::getStringFromType(candidate.second.getType())
                       << "that shares channels with another output on" << candidate.first.name;
        } else {
            kept.append(candidate);
        }
    }
    if (!dropped) {
        return;
    }
    outputs.clear();
    for (const auto& output : std::as_const(kept)) {
        outputs.insert(output.first, output.second);
    }
}

// With the main output on a DJ controller (a sound card with headphones of
// its own), the splitter cable mode and the mono mix make no sense: the
// headphones played the main mix only on the left. Both are turned off.
void SoundManagerAndroid::plainOutputsForController() {
    const SoundManagerConfig& config = m_pSoundManager->m_config;
    const auto outputs = config.getOutputs();
    for (auto it = outputs.cbegin(); it != outputs.cend(); ++it) {
        if (it.value().getType() != AudioPathType::Main) {
            continue;
        }
        for (const auto& pDevice : m_pSoundManager->m_pEnumerator->queryDevices()) {
            if (pDevice->getDeviceId() == it.key() &&
                    static_cast<int>(pDevice->getNumOutputChannels()) >= 4) {
                ControlObject::set(ConfigKey(QStringLiteral("[Master]"), QStringLiteral("headSplit")), 0.0);
                ControlObject::set(ConfigKey(QStringLiteral("[Master]"), QStringLiteral("mono_mixdown")), 0.0);
                return;
            }
        }
    }
}

void SoundManagerAndroid::keepVinylInputs() {
    SoundManagerConfig& config = m_pSoundManager->m_config;
    const UserSettingsPointer pSettings = m_pSoundManager->m_pConfig;
    const auto devices = m_pSoundManager->m_pEnumerator->queryDevices();
    const auto inputs = config.getInputs();
    for (int index = 0; index < 4; ++index) {
        const ConfigKey key(QStringLiteral("[Cutlab]"), QStringLiteral("vinyl_input_%1").arg(index + 1));
        bool configured = false;
        for (auto it = inputs.cbegin(); it != inputs.cend(); ++it) {
            if (it.value().getType() == AudioPathType::VinylControl &&
                    it.value().getIndex() == index) {
                configured = true;
                pSettings->setValue(key,
                        QStringLiteral("%1|%2").arg(it.key().name).arg(
                                it.value().getChannelGroup().getChannelBase()));
                break;
            }
        }
        if (configured) {
            continue;
        }
        const QString saved = pSettings->getValueString(key);
        const int separator = saved.lastIndexOf('|');
        if (separator <= 0) {
            continue;
        }
        const QString name = saved.left(separator);
        const int channelBase = saved.mid(separator + 1).toInt();
        for (const auto& pDevice : devices) {
            if (pDevice->getDeviceId().name == name &&
                    static_cast<int>(pDevice->getNumInputChannels()) >= channelBase + 2) {
                config.addInput(pDevice->getDeviceId(),
                        AudioInput(AudioPathType::VinylControl,
                                static_cast<unsigned char>(channelBase),
                                mixxx::audio::ChannelCount::stereo(),
                                static_cast<unsigned char>(index)));
                qInfo() << "Restored the vinyl control input" << index + 1 << "on" << name
                        << "channels" << channelBase + 1 << "-" << channelBase + 2;
                break;
            }
        }
    }
}

void SoundManagerAndroid::autoRouteToController() {
    if (!m_pSoundManager->m_pConfig->getValue(kAutoRouteControllerKey, true)) {
        return;
    }
    SoundManagerConfig& config = m_pSoundManager->m_config;
    // The Android enumerator suffixes USB devices with ": USB"
    SoundDevicePointer pController;
    // Cutlab: a known DJ mixer/controller wins over other cards with many
    // outputs (a sampler used only to take the timecode in, like the EP-133)
    const auto isDjController = [](const SoundDevicePointer& pDevice) {
        const QString name = pDevice->getDisplayName();
        for (const auto* pBrand : {"Mixtour", "Reloop", "DDJ", "Pioneer", "Numark", "Rane",
                     "Hercules", "Traktor", "Denon"}) {
            if (name.contains(QLatin1String(pBrand), Qt::CaseInsensitive)) {
                return true;
            }
        }
        return false;
    };
    for (const auto& pDevice : m_pSoundManager->m_pEnumerator->queryDevices()) {
        if (pDevice->getNumOutputChannels() < 4 ||
                !pDevice->getDisplayName().endsWith(QStringLiteral(": USB"))) {
            continue;
        }
        if (!pController) {
            pController = pDevice;
            continue;
        }
        const bool known = isDjController(pDevice);
        const bool knownCurrent = isDjController(pController);
        if ((known && !knownCurrent) ||
                (known == knownCurrent &&
                        pDevice->getNumOutputChannels() > pController->getNumOutputChannels())) {
            pController = pDevice;
        }
    }
    if (!pController || isConfiguredOutput(config, pController)) {
        return;
    }
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.31: with a Bluetooth speaker or headphones connected the
    // sound goes there (e.g. a DDJ-FLX4 for the controls and a JBL for the
    // sound): the sound card of the controller is not taken. Taking it
    // also claimed the USB audio interface of the same device as its MIDI,
    // and the two could fight (controls that stop answering for moments).
    for (const auto& pDevice : m_pSoundManager->m_pEnumerator->queryDevices()) {
        if (pDevice->getNumOutputChannels() > 0 &&
                pDevice->getDisplayName().endsWith(QStringLiteral(": Bluetooth"))) {
            qInfo() << "Bluetooth output" << pDevice->getDisplayName()
                    << "connected: the sound card of"
                    << pController->getDisplayName() << "is left alone";
            return;
        }
    }
    // [AI-generated text, Claude (Anthropic) — end]

    qInfo() << "DJ controller sound card detected, routing Main to channels 1-2 "
               "and Headphones to channels 3-4 of"
            << pController->getDisplayName();
    config.clearOutputs();
    config.addOutput(pController->getDeviceId(),
            AudioOutput(AudioPathType::Main, 0, mixxx::audio::ChannelCount::stereo(), 0));
    config.addOutput(pController->getDeviceId(),
            AudioOutput(AudioPathType::Headphones, 2, mixxx::audio::ChannelCount::stereo(), 0));
    // Play at the controller's own rate to avoid resampling
    const auto sampleRate = pController->getDefaultSampleRate();
    if (sampleRate.isValid()) {
        config.setSampleRate(sampleRate);
    }
    // The cable splitter preset is not used with a controller
    ControlObject::set(ConfigKey(QStringLiteral("[Master]"), QStringLiteral("headSplit")), 0.0);
    config.writeToDisk();
}

// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.32.2: headphones before the phone speaker. The main output is
// saved with the name of the device, so it stayed on the speaker with
// headphones (USB-C, wired or Bluetooth) connected. When the main output is
// the speaker and headphones are there, it goes to them. PortAudio with
// Oboe only sees the outputs there were when the app opened: plugged in
// later, the app offers to restart (DJView).
// [AI-generated text, Claude (Anthropic) — end]
void SoundManagerAndroid::preferHeadphones() {
    SoundManagerConfig& config = m_pSoundManager->m_config;
    auto& outputs = config.getOutputsRef();
    SoundDeviceId speaker;
    bool mainOnSpeaker = false;
    for (auto it = outputs.cbegin(); it != outputs.cend(); ++it) {
        if (it.value().getType() == AudioPathType::Main) {
            mainOnSpeaker = it.key().name.endsWith(QStringLiteral(": Speaker"));
            speaker = it.key();
            break;
        }
    }
    if (!mainOnSpeaker) {
        return;
    }
    SoundDevicePointer pHeadphones;
    for (const auto& pDevice : m_pSoundManager->m_pEnumerator->queryDevices()) {
        const QString name = pDevice->getDisplayName();
        const int channels = pDevice->getNumOutputChannels();
        if (channels <= 0) {
            continue;
        }
        const bool wired = name.endsWith(QStringLiteral(": Wired headphones")) ||
                name.endsWith(QStringLiteral(": Wired headset"));
        // A USB-C headset or dongle: 2 outputs (a DJ controller has 4)
        const bool usb = name.endsWith(QStringLiteral(": USB")) && channels <= 2;
        const bool bluetooth = name.endsWith(QStringLiteral(": Bluetooth"));
        if (wired || usb || bluetooth) {
            // Wired and USB first: Bluetooth comes 150-250 ms late
            if (!pHeadphones || (!bluetooth && pHeadphones->getDisplayName().endsWith(QStringLiteral(": Bluetooth")))) {
                pHeadphones = pDevice;
            }
        }
    }
    if (!pHeadphones) {
        return;
    }
    qInfo() << "Headphones connected: main output from" << speaker.name
            << "to" << pHeadphones->getDisplayName();
    QList<AudioOutput> moved;
    for (auto it = outputs.begin(); it != outputs.end();) {
        if (it.key() == speaker) {
            moved.append(it.value());
            it = outputs.erase(it);
        } else {
            ++it;
        }
    }
    for (const auto& output : std::as_const(moved)) {
        outputs.insert(pHeadphones->getDeviceId(), output);
    }
}

void SoundManagerAndroid::prepareSetup() {
    SoundManagerConfig& config = m_pSoundManager->m_config;
    if (config.getOutputs().isEmpty()) {
        qWarning() << "SoundManager on Android: No outputs configured in "
                      "SoundManagerConfig. Loading defaults...";
        config.loadDefaults(m_pSoundManager,
                SoundManagerConfig::API | SoundManagerConfig::DEVICES |
                        SoundManagerConfig::OTHER);
        config.writeToDisk();
    }
    autoRouteToController();
    preferHeadphones();
    removeClashingOutputs();
    plainOutputsForController();
    keepVinylInputs();
#ifdef __ANDROID_USB_AUDIO__
    // A USB sound card driven directly by Mixxx only plays at the rates it
    // supports (e.g. 44.1 kHz for the DDJ-400), there is no resampling.
    // Cutlab: with two cards (a controller playing and another one taking
    // the timecode in, e.g. a Mixtour and an EP-133) the rate has to suit
    // both, or the second card fails to open.
    const auto inputs = config.getInputs();
    QList<const SoundDeviceAndroidUsb*> usedCards;
    for (const auto& pDevice : m_pSoundManager->m_pEnumerator->queryDevices()) {
        const auto* pUsbDevice = dynamic_cast<const SoundDeviceAndroidUsb*>(pDevice.data());
        if (pUsbDevice && (isConfiguredOutput(config, pDevice) ||
                                  inputs.contains(pDevice->getDeviceId()))) {
            usedCards.append(pUsbDevice);
        }
    }
    const auto suitsAll = [&usedCards](int rate) {
        for (const auto* pCard : std::as_const(usedCards)) {
            if (!pCard->usbDevice()->sampleRates().contains(rate)) {
                return false;
            }
        }
        return true;
    };
    const int sampleRate = static_cast<int>(config.getSampleRate().value());
    if (!usedCards.isEmpty() && !suitsAll(sampleRate)) {
        int chosen = 0;
        for (const int rate : {44100, 48000, 96000, 88200}) {
            if (suitsAll(rate)) {
                chosen = rate;
                break;
            }
        }
        if (chosen == 0) {
            chosen = static_cast<int>(usedCards.first()->getDefaultSampleRate().value());
            qWarning() << "The USB sound cards in use share no sample rate";
        }
        qInfo() << "Sample rate" << sampleRate << "Hz doesn't suit every USB sound card, using"
                << chosen;
        config.setSampleRate(mixxx::audio::SampleRate(chosen));
    }
#endif
}

bool SoundManagerAndroid::skipFailedDevice(
        const SoundDevicePointer& pDevice, SoundDevicePointer* pMainClockRef) {
    // Never end up without any sound: skip the device and let
    // openFallbackOutput() open another one
    qWarning() << "Unable to open" << pDevice->getDisplayName() << ":" << pDevice->getError();
    if (*pMainClockRef == pDevice) {
        pMainClockRef->clear();
    }
    return true;
}

void SoundManagerAndroid::finishSetup(const std::vector<SoundDevicePointer>& devices,
        SoundDevicePointer* pMainClockRef,
        int* pOutputDevicesOpened,
        QSet<SoundDeviceId>* pDevicesNotFound) {
    openFallbackOutput(devices, pMainClockRef, pOutputDevicesOpened, pDevicesNotFound);

    // Android attenuates USB sound cards with the media volume. DJ
    // controllers have their own level knobs, so play at full scale.
    const SoundManagerConfig& config = m_pSoundManager->m_config;
    for (const auto& pDevice : devices) {
        if (isConfiguredOutput(config, pDevice) &&
                pDevice->getDisplayName().endsWith(QStringLiteral(": USB"))) {
            QNativeInterface::QAndroidApplication::runOnAndroidMainThread([]() {
                QJniObject context = QNativeInterface::QAndroidApplication::context();
                QJniObject::callStaticMethod<jboolean>("org/mixxx/AudioHelper",
                        "maximizeMediaVolumeForUsb",
                        "(Landroid/content/Context;)Z",
                        context.object<jobject>());
            });
            break;
        }
    }
}

void SoundManagerAndroid::openFallbackOutput(const std::vector<SoundDevicePointer>& devices,
        SoundDevicePointer* pMainClockRef,
        int* pOutputDevicesOpened,
        QSet<SoundDeviceId>* pDevicesNotFound) {
    const SoundManagerConfig& config = m_pSoundManager->m_config;
    for (const auto& pDevice : devices) {
        if (pDevice && pDevice->isOpen() &&
                pDevice->getDeviceId().name != kNetworkDeviceInternalName &&
                isConfiguredOutput(config, pDevice)) {
            // A physical output is playing
            return;
        }
    }

    qWarning() << "SoundManager on Android: No physical output device opened! "
                  "Forcing first available output device...";
    SoundDevicePointer targetDevice;
    for (const auto& pDevice : devices) {
        if (pDevice && pDevice->getNumOutputChannels() > 0 &&
                pDevice->getDeviceId().name != kNetworkDeviceInternalName) {
            if (pDevice->getDisplayName().contains(QStringLiteral("earpiece"), Qt::CaseInsensitive)) {
                continue;
            }
            if (pDevice->getHostAPI().contains(QStringLiteral("Oboe"), Qt::CaseInsensitive)) {
                // Prefer the built-in speaker, which is always present
                if (pDevice->getDisplayName().contains(QStringLiteral("Speaker"))) {
                    targetDevice = pDevice;
                    break;
                }
                if (!targetDevice || !targetDevice->getHostAPI().contains(QStringLiteral("Oboe"), Qt::CaseInsensitive)) {
                    targetDevice = pDevice;
                }
                continue;
            }
            if (!targetDevice) {
                targetDevice = pDevice;
            }
        }
    }
    if (!targetDevice) {
        return;
    }

    const auto channelCount = targetDevice->getNumOutputChannels() >= 2
            ? mixxx::audio::ChannelCount::stereo()
            : mixxx::audio::ChannelCount::mono();
    AudioOutput forcedOut(AudioPathType::Main, 0, channelCount, 0);
    auto pSource = m_pSoundManager->m_registeredSources.value(forcedOut);
    const CSAMPLE* pBuffer = pSource ? pSource->buffer(forcedOut).data() : nullptr;
    if (!pBuffer) {
        return;
    }
    targetDevice->clearOutputs();
    AudioOutputBuffer aob(forcedOut, pBuffer);
    targetDevice->addOutput(aob);
    targetDevice->setSampleRate(config.getSampleRate());
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.31.1: the buffer of the configuration is the one of the
    // device that went away. A DJ controller driven directly over USB runs
    // with 128 frames (2.7 ms); the phone speaker or Bluetooth through Oboe
    // with that cuts all the time (thousands of audio cuts in Diagnostics
    // after unplugging the DDJ-REV1). The fallback output gets at least 512
    // frames (10.7 ms at 48 kHz), what the speaker opens with at the start.
    constexpr unsigned int kFallbackMinFrames = 512;
    const unsigned int framesPerBuffer =
            std::max(config.getFramesPerBuffer(), kFallbackMinFrames);
    if (framesPerBuffer != config.getFramesPerBuffer()) {
        qInfo() << "Fallback output" << targetDevice->getDisplayName()
                << "opened with" << framesPerBuffer << "frames instead of"
                << config.getFramesPerBuffer();
    }
    targetDevice->setConfigFramesPerBuffer(framesPerBuffer);
    // [AI-generated text, Claude (Anthropic) — end]
    if (targetDevice->open(true, config.getSyncBuffers()) == SoundDeviceStatus::Ok) {
        *pMainClockRef = targetDevice;
        ++*pOutputDevicesOpened;
        pDevicesNotFound->remove(targetDevice->getDeviceId());
        // Not saved to the configuration on purpose: the configured device
        // (e.g. a DJ controller that isn't plugged in yet) must be used
        // again next time.
        qInfo() << "Successfully opened fallback Android audio device:"
                << targetDevice->getDisplayName();
    }
}

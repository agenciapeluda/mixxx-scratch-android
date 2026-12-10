#include "soundio/sounddeviceandroidusb.h"

#include <algorithm>
#include <array>
#include <cmath>
#include <cstring>

#include "control/controlobject.h"
#include "soundio/androidusbaudiodevice.h"
#include "soundio/soundmanager.h"
#include "util/math.h"
#include "waveform/visualplayposition.h"

namespace {

const QString kAppGroup = QStringLiteral("[App]");
constexpr int kUpdatesPerSecond = 30;
// Each USB transfer carries this much audio
constexpr int kTransferMillis = 2;
// The FIFOs and buffers are made once for this (the largest audio buffer
// the settings offer), see open()
constexpr int kMaxFramesPerBuffer = 4096;
// Lower bound of the audio queued at the USB controller
constexpr int kMinQueuedMillis = 8;

// Cutlab: what the inputs of the sound card receive, for the DVS settings.
// [Cutlab] usb_in_peak_1..8 is the peak level of each input channel over
// the last ~50 ms, usb_in_blocks counts the blocks of audio received and
// usb_in_channels is the number of input channels of the card.
const QString kCutlabGroup = QStringLiteral("[Cutlab]");
constexpr int kMeteredChannels = 8;

struct InputMeters {
    std::array<ControlObject*, kMeteredChannels> peaks;
    ControlObject* blocks;
    ControlObject* channels;
};

const InputMeters& inputMeters() {
    // Created once on the main thread with the first device, kept for the
    // whole session so QML can follow them
    static const InputMeters meters = [] {
        InputMeters m;
        for (int i = 0; i < kMeteredChannels; ++i) {
            m.peaks[i] = new ControlObject(
                    ConfigKey(kCutlabGroup, QStringLiteral("usb_in_peak_%1").arg(i + 1)));
        }
        m.blocks = new ControlObject(ConfigKey(kCutlabGroup, QStringLiteral("usb_in_blocks")));
        m.channels = new ControlObject(ConfigKey(kCutlabGroup, QStringLiteral("usb_in_channels")));
        return m;
    }();
    return meters;
}

} // namespace

void SoundDeviceAndroidUsb::createInputMeters() {
    inputMeters();
}

namespace {

int nextPowerOfTwo(int value) {
    int result = 1;
    while (result < value) {
        result <<= 1;
    }
    return result;
}

} // namespace

SoundDeviceAndroidUsb::SoundDeviceAndroidUsb(UserSettingsPointer config,
        SoundManager* sm,
        std::shared_ptr<mixxx::androidusb::AndroidUsbAudioDevice> pDevice)
        : SoundDevice(config, sm),
          m_pDevice(std::move(pDevice)),
          m_framesPerBuffer(0),
          m_isClkRef(false),
          m_open(false),
          m_audioLatencyUsage(kAppGroup, QStringLiteral("audio_latency_usage")),
          m_framesSinceAudioLatencyUsageUpdate(0) {
    // The ": USB" suffix lets the audio presets recognize USB sound cards. The
    // host API is the Android one, so the device is listed with the others.
    m_strDisplayName = QStringLiteral("%1 directo: USB").arg(m_pDevice->productName());
    m_deviceId.name = m_strDisplayName;
    m_deviceId.deviceIndex = 0;
    m_hostAPI = QStringLiteral("Android Oboe");
    m_numOutputChannels = mixxx::audio::ChannelCount(m_pDevice->outputFormat().channels);
    m_numInputChannels = mixxx::audio::ChannelCount(
            m_pDevice->hasCapture() ? m_pDevice->captureFormat().channels : 0);
    m_sampleRate = getDefaultSampleRate();
    inputMeters();
}

SoundDeviceAndroidUsb::~SoundDeviceAndroidUsb() {
    if (m_open) {
        close();
    }
}

mixxx::audio::SampleRate SoundDeviceAndroidUsb::getDefaultSampleRate() const {
    const QList<int> rates = m_pDevice->sampleRates();
    if (rates.contains(44100)) {
        return mixxx::audio::SampleRate(44100);
    }
    if (rates.contains(48000)) {
        return mixxx::audio::SampleRate(48000);
    }
    return mixxx::audio::SampleRate(rates.isEmpty() ? 44100 : rates.first());
}

SoundDeviceStatus SoundDeviceAndroidUsb::open(bool isClkRefDevice, int syncBuffers) {
    Q_UNUSED(syncBuffers);
    if (m_open) {
        return SoundDeviceStatus::Ok;
    }
    const int sampleRate = static_cast<int>(m_sampleRate.value());
    if (!m_pDevice->outputFormat().supportsRate(sampleRate) &&
            !m_pDevice->sampleRates().contains(sampleRate)) {
        m_lastError = QObject::tr("%1 doesn't support a sample rate of %2 Hz")
                              .arg(m_pDevice->productName(), QString::number(sampleRate));
        qWarning() << m_lastError;
        return SoundDeviceStatus::Error;
    }
    m_framesPerBuffer = m_configFramesPerBuffer > 0 ? m_configFramesPerBuffer : 512;
    const int channels = m_pDevice->outputFormat().channels;
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.50 (Lui, S23): changing the output from the speaker to the
    // REV1 closed the app. The USB event thread runs the whole engine here
    // (this device is the clock) and, when a stop took longer than its
    // timeout, it was still inside render()/readProcess() while the main
    // thread opened the device again and replaced the FIFOs and the buffers
    // under it. Now they are made once, big enough for any buffer size
    // (kMaxFramesPerBuffer), and only emptied when the device opens again:
    // no memory the event thread may be using is ever freed or moved.
    if (m_engineBuffer.capacity() < static_cast<size_t>(kMaxFramesPerBuffer * channels)) {
        m_engineBuffer.reserve(kMaxFramesPerBuffer * channels);
    }
    m_engineBuffer.assign(m_framesPerBuffer * channels, 0);
    // Enough for one transfer at up to 192 kHz
    const size_t renderSamples = (192 * kTransferMillis + 64) * channels;
    if (m_renderBuffer.capacity() < renderSamples) {
        m_renderBuffer.reserve(renderSamples);
    }
    m_renderBuffer.assign(renderSamples, 0);
    if (!m_pFifo) {
        m_pFifo = std::make_unique<FIFO<CSAMPLE>>(
                nextPowerOfTwo((kMaxFramesPerBuffer * 4 + 1024) * channels));
    } else {
        m_pFifo->flushReadData(m_pFifo->readAvailable());
    }
    m_isClkRef = isClkRefDevice;
    m_renderedFrames = 0;
    if (!m_isClkRef) {
        m_secondaryFeed.reset(sampleRate,
                channels,
                kTransferMillis * sampleRate / 1000,
                static_cast<int>(m_framesPerBuffer));
    }
    // [AI-generated text, Claude (Anthropic) — end]

    // Cutlab: the inputs of the sound card, filled on the USB event thread
    if (m_pDevice->hasCapture()) {
        const int inChannels = m_pDevice->captureFormat().channels;
        if (!m_pInputFifo) {
            m_pInputFifo = std::make_unique<FIFO<CSAMPLE>>(
                    nextPowerOfTwo((kMaxFramesPerBuffer * 8 + 4096) * inChannels));
        } else {
            m_pInputFifo->flushReadData(m_pInputFifo->readAvailable());
        }
        const size_t scratchSamples = (192 * kTransferMillis + 64) * inChannels;
        if (m_captureScratch.capacity() < scratchSamples) {
            m_captureScratch.reserve(scratchSamples);
        }
        m_captureScratch.assign(scratchSamples, 0);
        if (m_inputBuffer.capacity() < static_cast<size_t>(kMaxFramesPerBuffer * inChannels)) {
            m_inputBuffer.reserve(kMaxFramesPerBuffer * inChannels);
        }
        m_inputBuffer.assign(m_framesPerBuffer * inChannels, 0);
        m_pDevice->setCaptureCallback([this](const uint8_t* pData, int frames) {
            capture(pData, frames);
        });
    }

    // Queue roughly one engine buffer at the USB controller
    const int bufferMillis = static_cast<int>(
            std::ceil(m_framesPerBuffer * 1000.0 / sampleRate));
    const int queuedMillis = std::max(kMinQueuedMillis, bufferMillis);
    const int numTransfers = std::max(3, (queuedMillis + kTransferMillis - 1) / kTransferMillis);

    if (m_isClkRef) {
        // The engine renders at this rate. Without it, the engine kept its
        // default of 44.1 kHz and a device opened at 48 kHz played 8.8% too
        // fast and too high. Like SoundDevicePortAudio, also the latency for
        // the waveforms.
        ControlObject::set(ConfigKey(kAppGroup, QStringLiteral("samplerate")), sampleRate);
        ControlObject::set(ConfigKey(kAppGroup, QStringLiteral("output_latency_ms")),
                queuedMillis);
    }

    m_open = true;
    if (!m_pDevice->startOutput(sampleRate,
                kTransferMillis,
                numTransfers,
                [this](uint8_t* pDestination, int frames) {
                    render(pDestination, frames);
                })) {
        m_open = false;
        m_lastError = QObject::tr("Unable to start the USB audio stream of %1")
                              .arg(m_pDevice->productName());
        qWarning() << m_lastError;
        return SoundDeviceStatus::Error;
    }
    qInfo() << "Opened direct USB audio device" << m_strDisplayName << sampleRate
            << "Hz, buffer" << m_framesPerBuffer << "frames, clock reference:" << m_isClkRef;
    return SoundDeviceStatus::Ok;
}

bool SoundDeviceAndroidUsb::isOpen() const {
    return m_open;
}

SoundDeviceStatus SoundDeviceAndroidUsb::close() {
    if (!m_open) {
        return SoundDeviceStatus::Ok;
    }
    m_open = false;
    m_inputStarted = false;
    m_extraInputMarginFrames = 0;
    m_pDevice->stopOutput();
    m_pDevice->setCaptureCallback(nullptr);
    return SoundDeviceStatus::Ok;
}

void SoundDeviceAndroidUsb::readProcess(SINT framesPerBuffer) {
    if (!m_open || !m_pInputFifo || !m_pDevice->hasCapture()) {
        return;
    }
    const int channels = m_pDevice->captureFormat().channels;
    const SINT frames = std::min<SINT>(framesPerBuffer, m_framesPerBuffer);
    const int samples = static_cast<int>(frames) * channels;
    if (static_cast<int>(m_inputBuffer.size()) < samples) {
        m_inputBuffer.resize(samples);
    }
    // Keep the latency low: drop what piled up beyond this buffer and a
    // small margin (half a buffer, at least 3 USB transfers). Up to 1.28 it
    // kept up to 3 extra buffers waiting, which the timecode of the DVS read
    // late (about 30 ms at 512 frames).
    // 1.30: when the input ran short (a burst of CPU delayed the USB
    // transfers and the timecode got a hole of silence, a cut of the deck
    // that follows it), the margin grows by a quarter buffer, up to one more
    // buffer, and shrinks back a transfer at a time after 20 s without it.
    const int transferFrames = kTransferMillis * static_cast<int>(m_sampleRate.value()) / 1000;
    const int marginFrames = std::max<int>(static_cast<int>(frames) / 2, 3 * transferFrames) +
            m_extraInputMarginFrames;
    const int backlog = m_pInputFifo->readAvailable() - samples - marginFrames * channels;
    if (backlog > 0) {
        m_pInputFifo->releaseReadRegions(backlog - backlog % channels);
    }
    const int read = m_pInputFifo->read(m_inputBuffer.data(), samples);
    if (read < samples) {
        std::fill(m_inputBuffer.begin() + std::max(0, read), m_inputBuffer.begin() + samples, 0.0f);
    }
    if (read >= samples) {
        m_inputStarted = true;
    }
    if (read < samples && m_inputStarted) {
        m_pSoundManager->inputUnderflowHappened();
        m_extraInputMarginFrames = std::min<int>(static_cast<int>(frames),
                m_extraInputMarginFrames + std::max<int>(1, static_cast<int>(frames) / 4));
        m_buffersSinceInputShort = 0;
    } else if (m_extraInputMarginFrames > 0 &&
            ++m_buffersSinceInputShort * frames > 20 * static_cast<SINT>(m_sampleRate.value())) {
        m_extraInputMarginFrames = std::max(0, m_extraInputMarginFrames - std::max(1, transferFrames));
        m_buffersSinceInputShort = 0;
    }
    composeInputBuffer(m_inputBuffer.data(), frames, 0, channels);
    // Hand the inputs to their destinations (vinyl control, microphones).
    // Without this the inputs were read but never reached the timecode
    // decoder: the engine showed the input as used, the scope stayed empty.
    m_pSoundManager->pushInputBuffers(m_audioInputs, frames);
}

void SoundDeviceAndroidUsb::capture(const uint8_t* pData, int frames) {
    if (!m_pInputFifo) {
        return;
    }
    const auto& format = m_pDevice->captureFormat();
    const int samples = frames * format.channels;
    if (static_cast<int>(m_captureScratch.size()) < samples) {
        m_captureScratch.resize(samples);
    }
    const uint8_t* pIn = pData;
    // Little endian signed integers to float
    if (format.subframeBytes == 3) {
        for (int i = 0; i < samples; ++i) {
            int32_t value = pIn[0] | (pIn[1] << 8) | (pIn[2] << 16);
            if (value & 0x800000) {
                value |= ~0xffffff;
            }
            m_captureScratch[i] = static_cast<CSAMPLE>(value / 8388608.0);
            pIn += 3;
        }
    } else if (format.subframeBytes == 4) {
        for (int i = 0; i < samples; ++i) {
            const auto value = static_cast<int32_t>(static_cast<uint32_t>(pIn[0]) |
                    (static_cast<uint32_t>(pIn[1]) << 8) |
                    (static_cast<uint32_t>(pIn[2]) << 16) |
                    (static_cast<uint32_t>(pIn[3]) << 24));
            m_captureScratch[i] = static_cast<CSAMPLE>(value / 2147483648.0);
            pIn += 4;
        }
    } else {
        for (int i = 0; i < samples; ++i) {
            const auto value = static_cast<int16_t>(pIn[0] | (pIn[1] << 8));
            m_captureScratch[i] = static_cast<CSAMPLE>(value / 32768.0f);
            pIn += 2;
        }
    }
    m_pInputFifo->write(m_captureScratch.data(), samples);

    // Levels for the DVS settings, about 20 times a second
    const int meteredChannels = std::min(format.channels, kMeteredChannels);
    for (int frame = 0; frame < frames; ++frame) {
        for (int c = 0; c < meteredChannels; ++c) {
            const CSAMPLE level = std::fabs(m_captureScratch[frame * format.channels + c]);
            if (level > m_inputPeaks[c]) {
                m_inputPeaks[c] = level;
            }
        }
    }
    m_framesSinceMeterUpdate += frames;
    if (m_framesSinceMeterUpdate >= static_cast<int>(m_sampleRate.value()) / 20) {
        const InputMeters& meters = inputMeters();
        for (int c = 0; c < kMeteredChannels; ++c) {
            meters.peaks[c]->set(c < meteredChannels ? m_inputPeaks[c] : 0.0);
            m_inputPeaks[c] = 0;
        }
        meters.channels->set(format.channels);
        meters.blocks->set(meters.blocks->get() + 1);
        m_framesSinceMeterUpdate = 0;
    }
}

void SoundDeviceAndroidUsb::writeProcess(SINT framesPerBuffer) {
    // Only used when another device drives the engine (e.g. the speaker of
    // the tablet plays the main mix and this device the headphones)
    if (!m_open || m_isClkRef || !m_pFifo) {
        return;
    }
    const int channels = m_pDevice->outputFormat().channels;
    const SINT frames = std::min<SINT>(framesPerBuffer, m_framesPerBuffer);
    composeOutputBuffer(m_engineBuffer.data(), frames, 0, channels);
    // The two clocks drift apart: drop a buffer when too much is queued
    if (m_pFifo->readAvailable() > 3 * m_framesPerBuffer * channels) {
        m_pSoundManager->underflowHappened(27);
        return;
    }
    if (m_pFifo->write(m_engineBuffer.data(), frames * channels) < frames * channels) {
        m_pSoundManager->underflowHappened(27);
    }
}

QString SoundDeviceAndroidUsb::getError() const {
    return m_lastError;
}

void SoundDeviceAndroidUsb::processEngine() {
    const int channels = m_pDevice->outputFormat().channels;
    const double sampleRate = m_sampleRate.toDouble();

    // Time until the first frame of this buffer reaches the DAC
    m_clkRefTimer.start();
    const int queuedFrames = m_pFifo->readAvailable() / channels + m_pDevice->framesInFlight();
    VisualPlayPosition::setCallbackEntryToDacSecs(
            math_max(queuedFrames / sampleRate, 0.0001), m_clkRefTimer);

    m_pSoundManager->readProcess(m_framesPerBuffer);
    m_pSoundManager->onDeviceOutputCallback(m_framesPerBuffer);
    composeOutputBuffer(m_engineBuffer.data(), m_framesPerBuffer, 0, channels);
    m_pSoundManager->writeProcess(m_framesPerBuffer);
    m_pSoundManager->processUnderflowHappened(m_framesPerBuffer);

    m_pFifo->write(m_engineBuffer.data(), m_framesPerBuffer * channels);
    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.52: a callback that used most of its time is the one that
    // makes the next one late; counted so the log says how often
    if (m_clkRefTimer.elapsed().toDoubleSeconds() > 0.8 * m_framesPerBuffer / sampleRate) {
        m_pSoundManager->underflowHappened(30);
    }
    // [AI-generated text, Claude (Anthropic) — end]
    updateAudioLatencyUsage(m_framesPerBuffer);
}

void SoundDeviceAndroidUsb::render(uint8_t* pDestination, int frames) {
    const int channels = m_pDevice->outputFormat().channels;
    const int subframeBytes = m_pDevice->outputFormat().subframeBytes;
    const int samples = frames * channels;
    // Cutlab 1.33.50: closing or closed (a stop that timed out): silence,
    // and the engine is not run from a device that is going away
    if (!m_open || !m_pFifo) {
        std::memset(pDestination, 0, static_cast<size_t>(samples) * subframeBytes);
        return;
    }
    if (static_cast<int>(m_renderBuffer.size()) < samples) {
        m_renderBuffer.resize(samples);
    }

    if (m_isClkRef) {
        // Cutlab 1.33.52: no other transfer queued when one is refilled: the
        // card has nothing to play from now until this one is submitted, a
        // hole that the engine counters could not see. Not the first second.
        m_renderedFrames += frames;
        if (m_renderedFrames > static_cast<SINT>(m_sampleRate.value()) &&
                m_pDevice->framesInFlight() <= 0) {
            m_pSoundManager->underflowHappened(29);
        }
        while (m_pFifo->readAvailable() < samples) {
            processEngine();
        }
        const int read = m_pFifo->read(m_renderBuffer.data(), samples);
        if (read < samples) {
            if (m_open) {
                m_pSoundManager->underflowHappened(28);
            }
            std::fill(m_renderBuffer.begin() + read, m_renderBuffer.begin() + samples, 0.0f);
        }
    } else {
        // Cutlab 1.33.52: another device is the clock; a cushion against the
        // delays of the engine thread and a follow-up of the drift between the
        // two clocks (see UsbSecondaryFeed)
        const auto result = m_secondaryFeed.process(m_pFifo.get(), m_renderBuffer.data(), frames);
        if (result == UsbSecondaryFeed<FIFO<CSAMPLE>>::Result::RanDry && m_open) {
            m_pSoundManager->underflowHappened(28);
        }
    }

    // Float to little endian signed integers
    uint8_t* pOut = pDestination;
    if (subframeBytes == 3) {
        for (int i = 0; i < samples; ++i) {
            const float sample = std::clamp(m_renderBuffer[i], -1.0f, 1.0f);
            const auto value = static_cast<int32_t>(std::lrint(sample * 8388607.0f));
            *pOut++ = static_cast<uint8_t>(value & 0xff);
            *pOut++ = static_cast<uint8_t>((value >> 8) & 0xff);
            *pOut++ = static_cast<uint8_t>((value >> 16) & 0xff);
        }
    } else if (subframeBytes == 4) {
        // 24 or 32 bit resolution in 32 bit slots, left aligned
        for (int i = 0; i < samples; ++i) {
            const double sample = std::clamp(m_renderBuffer[i], -1.0f, 1.0f);
            const auto value = static_cast<int32_t>(std::llrint(sample * 2147483647.0));
            *pOut++ = static_cast<uint8_t>(value & 0xff);
            *pOut++ = static_cast<uint8_t>((value >> 8) & 0xff);
            *pOut++ = static_cast<uint8_t>((value >> 16) & 0xff);
            *pOut++ = static_cast<uint8_t>((value >> 24) & 0xff);
        }
    } else {
        for (int i = 0; i < samples; ++i) {
            const float sample = std::clamp(m_renderBuffer[i], -1.0f, 1.0f);
            const auto value = static_cast<int16_t>(std::lrint(sample * 32767.0f));
            *pOut++ = static_cast<uint8_t>(value & 0xff);
            *pOut++ = static_cast<uint8_t>((value >> 8) & 0xff);
        }
    }
}

void SoundDeviceAndroidUsb::updateAudioLatencyUsage(SINT framesPerBuffer) {
    m_timeInAudioCallback += m_clkRefTimer.elapsed();
    m_framesSinceAudioLatencyUsageUpdate += framesPerBuffer;
    if (m_framesSinceAudioLatencyUsageUpdate > m_sampleRate.toDouble() / kUpdatesPerSecond) {
        const double secInAudioCb = m_timeInAudioCallback.toDoubleSeconds();
        m_audioLatencyUsage.set(secInAudioCb /
                (m_framesSinceAudioLatencyUsageUpdate / m_sampleRate.toDouble()));
        m_timeInAudioCallback = mixxx::Duration::empty();
        m_framesSinceAudioLatencyUsageUpdate = 0;
    }
}

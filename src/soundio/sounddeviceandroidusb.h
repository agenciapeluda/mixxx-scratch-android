#pragma once

#include <array>

#include <atomic>
#include <memory>
#include <vector>

#include "control/pollingcontrolproxy.h"
#include "soundio/sounddevice.h"
#include "soundio/usbsecondaryfeed.h"
#include "util/duration.h"
#include "util/fifo.h"
#include "util/performancetimer.h"

namespace mixxx {
namespace androidusb {
class AndroidUsbAudioDevice;
}
} // namespace mixxx

/// Sound device for a USB audio interface driven directly by Mixxx on Android
/// (see AndroidUsbAudioDevice). When it is the clock reference, the engine is
/// processed on the USB event thread whenever the USB transfers need data.
class SoundDeviceAndroidUsb : public SoundDevice {
  public:
    // Cutlab: creates the [Cutlab] usb_in_* level controls of the inputs
    static void createInputMeters();

    SoundDeviceAndroidUsb(UserSettingsPointer config,
            SoundManager* sm,
            std::shared_ptr<mixxx::androidusb::AndroidUsbAudioDevice> pDevice);
    ~SoundDeviceAndroidUsb() override;

    SoundDeviceStatus open(bool isClkRefDevice, int syncBuffers) override;
    bool isOpen() const override;
    SoundDeviceStatus close() override;
    void readProcess(SINT framesPerBuffer) override;
    void writeProcess(SINT framesPerBuffer) override;
    QString getError() const override;
    mixxx::audio::SampleRate getDefaultSampleRate() const override;

    const std::shared_ptr<mixxx::androidusb::AndroidUsbAudioDevice>& usbDevice() const {
        return m_pDevice;
    }

  private:
    void render(uint8_t* pDestination, int frames);
    void processEngine();
    void updateAudioLatencyUsage(SINT framesPerBuffer);

    std::shared_ptr<mixxx::androidusb::AndroidUsbAudioDevice> m_pDevice;
    std::unique_ptr<FIFO<CSAMPLE>> m_pFifo;
    // Cutlab 1.33.52: the feed when another device is the clock
    UsbSecondaryFeed<FIFO<CSAMPLE>> m_secondaryFeed;
    std::vector<CSAMPLE> m_engineBuffer;
    std::vector<CSAMPLE> m_renderBuffer;
    // Cutlab: audio input (vinyl control, microphone) of the sound card
    std::unique_ptr<FIFO<CSAMPLE>> m_pInputFifo;
    std::vector<CSAMPLE> m_captureScratch;
    // Peak of each input channel since the last meter update
    std::array<CSAMPLE, 8> m_inputPeaks{};
    int m_framesSinceMeterUpdate = 0;
    std::vector<CSAMPLE> m_inputBuffer;
    // Extra input margin after the input ran short (frames), and the
    // buffers read since (see readProcess)
    int m_extraInputMarginFrames = 0;
    int m_buffersSinceInputShort = 0;
    // The capture started (a whole buffer came in): only from then on a
    // short input counts
    bool m_inputStarted = false;
    void capture(const uint8_t* pData, int frames);
    SINT m_framesPerBuffer;
    bool m_isClkRef;
    std::atomic<bool> m_open;
    QString m_lastError;

    PollingControlProxy m_audioLatencyUsage;
    PerformanceTimer m_clkRefTimer;
    mixxx::Duration m_timeInAudioCallback;
    SINT m_framesSinceAudioLatencyUsageUpdate;
    SINT m_renderedFrames = 0;
};

#pragma once

#include <portaudio.h>

#include <QString>
#include <condition_variable>
#include <memory>
#include <vector>

#include "control/pollingcontrolproxy.h"
#include "soundio/sounddevice.h"
#include "soundio/soundmanagerconfig.h"
#include "util/duration.h"
#include "util/fifo.h"
#include "util/performancetimer.h"

class SoundManager;

class SoundDevicePortAudio : public SoundDevice {
  public:
    SoundDevicePortAudio(UserSettingsPointer config,
            SoundManager* sm,
            const PaDeviceInfo* deviceInfo,
            PaHostApiTypeId deviceTypeId,
            unsigned int devIndex);
    ~SoundDevicePortAudio() override;

    SoundDeviceStatus open(bool isClkRefDevice, int syncBuffers) override;
    bool isOpen() const override;
    SoundDeviceStatus close() override;
    void readProcess(SINT framesPerBuffer) override;
    void writeProcess(SINT framesPerBuffer) override;
    QString getError() const override;

    // This callback function gets called every time the sound device runs out of
    // samples (ie. when it needs more sound to play)
    int callbackProcess(const SINT framesPerBuffer,
                        CSAMPLE *output, const CSAMPLE* in,
                        const PaStreamCallbackTimeInfo *timeInfo,
                        PaStreamCallbackFlags statusFlags);
    // Same as above but with drift correction
    int callbackProcessDrift(const SINT framesPerBuffer,
                        CSAMPLE *output, const CSAMPLE* in,
                        const PaStreamCallbackTimeInfo *timeInfo,
                        PaStreamCallbackFlags statusFlags);
    // The same as above but drives the MixxEngine
    int callbackProcessClkRef(const SINT framesPerBuffer,
                        CSAMPLE *output, const CSAMPLE* in,
                        const PaStreamCallbackTimeInfo *timeInfo,
                        PaStreamCallbackFlags statusFlags);

    // Callback called once the process callback returns paAbort.
    void finishedCallback();

    mixxx::audio::SampleRate getDefaultSampleRate() const override {
        return m_deviceInfo ? mixxx::audio::SampleRate::fromDouble(
                                      m_deviceInfo->defaultSampleRate)
                            : SoundManagerConfig::kMixxxDefaultSampleRate;
    }

    // [AI-generated text, Claude (Anthropic) — start]
    // Cutlab 1.33.47: what the callbacks of one opened stream get. When a
    // stream does not stop on close (Android, changing the latency: the
    // finish callback timed out), its callback kept running the engine
    // next to the new stream's, two threads in the engine at once, and it
    // crashed in RubberBand. A stream whose generation is not the current
    // one only writes silence and asks to abort.
    struct StreamContext {
        SoundDevicePortAudio* pDevice;
        int generation;
        int outputChannels;
    };
    bool isCurrentStream(const StreamContext* pContext) const {
        return pContext->generation ==
                m_streamGeneration.load(std::memory_order_acquire);
    }
    // [AI-generated text, Claude (Anthropic) — end]

  private:
    void updateCallbackEntryToDacTime(
            SINT framesPerBuffer, const PaStreamCallbackTimeInfo* timeInfo);
    void updateAudioLatencyUsage(const SINT framesPerBuffer);

    void makeStreamInactiveAndWait();

    // PortAudio stream for this device.
    std::atomic<PaStream*> m_pStream;
    // Struct containing information about this device. Don't free() it, it
    // belongs to PortAudio.
    const PaDeviceInfo* m_deviceInfo;
    const PaHostApiTypeId m_deviceTypeId;
    // Description of the output stream going to the soundcard.
    PaStreamParameters m_outputParams;
    // Description of the input stream coming from the soundcard.
    PaStreamParameters m_inputParams;
    std::unique_ptr<FIFO<CSAMPLE>> m_outputFifo;
    std::unique_ptr<FIFO<CSAMPLE>> m_inputFifo;
    int m_outputDrift;
    int m_inputDrift;

    // A string describing the last PortAudio error to occur.
    QString m_lastError;
    // Whether we have set the thread priority to realtime or not.
    bool m_bSetThreadPriority;
    PollingControlProxy m_audioLatencyUsage;
    mixxx::Duration m_timeInAudioCallback;
    int m_framesSinceAudioLatencyUsageUpdate;
    int m_syncBuffers;
    int m_invalidTimeInfoCount;
    PerformanceTimer m_clkRefTimer;
    PaTime m_lastCallbackEntrytoDacSecs;
    std::atomic<int> m_callbackResult;
    std::mutex m_finishedMutex;
    std::condition_variable m_finishedCV;
    bool m_bFinished;
    // Cutlab 1.33.47 (AI-generated, Claude): kept for the life of the
    // device, a stalled stream may still call back with its own
    std::atomic<int> m_streamGeneration{0};
    std::vector<std::unique_ptr<StreamContext>> m_streamContexts;
};

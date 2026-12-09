#pragma once

// Cutlab 1.33.52: looks at what is about to leave the main output and counts
// the two ways a short cut sounds, even when no buffer was late:
//   * a hole: a run of exact silence (4 to 4800 frames) between two stretches
//     of audible sound;
//   * a step: a jump between two neighbouring samples bigger than 0.6.
// It only reads the buffer and writes atomics (no log, no lock, no allocation),
// so it is safe in the audio callback. SoundManager::logUnderflows() reads
// the summary every 5 s from the main thread.
//
// [AI-generated, Claude (Anthropic)]

#include <QDateTime>
#include <QString>
#include <atomic>
#include <chrono>
#include <cmath>
#include <cstddef>
#include <cstdint>

class GlitchDetector {
  public:
    struct Summary {
        int holes = 0;
        int worstHoleFrames = 0;
        int steps = 0;
        float worstStep = 0.0f;
        // ms since the epoch of the last event (0 if none)
        qint64 lastAtMs = 0;
    };

    /// Audio thread only. pBuf is interleaved stereo.
    void process(const float* pBuf, std::size_t numSamples) {
        const std::size_t frames = numSamples / 2;
        for (std::size_t i = 0; i < frames; ++i) {
            const float l = pBuf[2 * i];
            const float r = pBuf[2 * i + 1];
            const float stepL = std::fabs(l - m_lastL);
            const float stepR = std::fabs(r - m_lastR);
            const float step = stepL > stepR ? stepL : stepR;
            if (m_haveLast && step > kStepThreshold) {
                m_steps.fetch_add(1, std::memory_order_relaxed);
                raiseWorstStep(step);
                markNow();
            }
            const float level = std::fabs(l) > std::fabs(r) ? std::fabs(l) : std::fabs(r);
            if (level < kSilence) {
                if (m_zeroRun == 0) {
                    m_levelBefore = m_lastLevel;
                }
                ++m_zeroRun;
            } else {
                if (m_zeroRun >= kMinHole && m_zeroRun <= kMaxHole &&
                        m_levelBefore > kAudible && level > kAudible) {
                    m_holes.fetch_add(1, std::memory_order_relaxed);
                    raiseWorstHole(static_cast<int>(m_zeroRun));
                    markNow();
                }
                m_zeroRun = 0;
            }
            m_lastL = l;
            m_lastR = r;
            m_lastLevel = level;
            m_haveLast = true;
        }
    }

    /// Main thread. Returns what happened since the last call.
    Summary take() {
        Summary s;
        const int holes = m_holes.load(std::memory_order_relaxed);
        const int steps = m_steps.load(std::memory_order_relaxed);
        s.holes = holes - m_holesLogged;
        s.steps = steps - m_stepsLogged;
        m_holesLogged = holes;
        m_stepsLogged = steps;
        s.worstHoleFrames = m_worstHole.exchange(0, std::memory_order_relaxed);
        s.worstStep = static_cast<float>(m_worstStepMilli.exchange(0, std::memory_order_relaxed)) /
                1000.0f;
        const qint64 lastNs = m_lastNs.load(std::memory_order_relaxed);
        if (lastNs != 0 && (s.holes > 0 || s.steps > 0)) {
            const qint64 nowNs = nowSteadyNs();
            s.lastAtMs = QDateTime::currentMSecsSinceEpoch() - (nowNs - lastNs) / 1000000;
        }
        return s;
    }

  private:
    static constexpr float kStepThreshold = 0.6f;
    static constexpr float kSilence = 1e-6f;
    static constexpr float kAudible = 0.02f;
    static constexpr std::size_t kMinHole = 4;
    static constexpr std::size_t kMaxHole = 4800;

    static qint64 nowSteadyNs() {
        return std::chrono::duration_cast<std::chrono::nanoseconds>(
                       std::chrono::steady_clock::now().time_since_epoch())
                .count();
    }
    void markNow() {
        m_lastNs.store(nowSteadyNs(), std::memory_order_relaxed);
    }
    void raiseWorstStep(float step) {
        const int milli = static_cast<int>(step * 1000.0f);
        int cur = m_worstStepMilli.load(std::memory_order_relaxed);
        while (milli > cur &&
                !m_worstStepMilli.compare_exchange_weak(cur, milli, std::memory_order_relaxed)) {
        }
    }
    void raiseWorstHole(int frames) {
        int cur = m_worstHole.load(std::memory_order_relaxed);
        while (frames > cur &&
                !m_worstHole.compare_exchange_weak(cur, frames, std::memory_order_relaxed)) {
        }
    }

    // audio thread only
    float m_lastL = 0.0f;
    float m_lastR = 0.0f;
    float m_lastLevel = 0.0f;
    float m_levelBefore = 0.0f;
    std::size_t m_zeroRun = 0;
    bool m_haveLast = false;

    // shared
    std::atomic<int> m_holes{0};
    std::atomic<int> m_steps{0};
    std::atomic<int> m_worstHole{0};
    std::atomic<int> m_worstStepMilli{0};
    std::atomic<qint64> m_lastNs{0};

    // main thread only
    int m_holesLogged = 0;
    int m_stepsLogged = 0;
};

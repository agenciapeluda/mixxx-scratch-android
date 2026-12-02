#pragma once

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <vector>

#include "audio/types.h"
#include "util/types.h"

/// Cutlab 1.33.6: "tape stop" for one stem (INST BREAK). The deck decodes and
/// stretches all the stems together, so a stem can't have its own read speed
/// there. This one keeps the last seconds of the stem in a ring and, while
/// braking, plays them back with a speed that falls to zero: the pitch drops
/// like the PLAY brake of a turntable while the other stems keep playing. On
/// release the stem comes back at the live position (the song kept going
/// underneath, like letting go of a platter that was stopped by hand), with a
/// short crossfade.
class StemBrake {
  public:
    StemBrake()
            : m_history(kCapacity * 2, 0.0f) {
    }

    bool active() const {
        return m_state != State::Idle;
    }

    /// Processes `frames` stereo frames in place. `brakeMillis` is the time the
    /// speed takes to reach zero.
    void process(CSAMPLE* pStereo, SINT frames, bool brake, double sampleRate, double brakeMillis) {
        const uint64_t liveStart = m_writePos;
        for (SINT i = 0; i < frames; ++i) {
            const uint64_t slot = (m_writePos++) & kMask;
            m_history[slot * 2] = pStereo[i * 2];
            m_history[slot * 2 + 1] = pStereo[i * 2 + 1];
        }
        if (m_state == State::Idle && !brake) {
            return;
        }
        const uint64_t written = m_writePos;
        const double brakeFrames = std::max(1.0, brakeMillis * 0.001 * sampleRate);
        const double speedStep = 1.0 / brakeFrames;
        const double fadeStep = 1.0 / std::max(1.0, 0.03 * sampleRate);

        if (brake && (m_state == State::Idle || m_state == State::Returning)) {
            if (m_state == State::Idle) {
                m_readPos = static_cast<double>(liveStart);
                m_speed = 1.0;
            }
            // Pressed again while coming back: take the tape from where it is
            m_state = m_speed > 0.0 ? State::Braking : State::Held;
            m_fade = 0.0;
        } else if (!brake && (m_state == State::Braking || m_state == State::Held)) {
            m_state = State::Returning;
            m_fade = 0.0;
        }

        for (SINT i = 0; i < frames; ++i) {
            float tapeL = 0.0f;
            float tapeR = 0.0f;
            if (m_speed > 0.0) {
                const uint64_t index = static_cast<uint64_t>(m_readPos);
                const float frac = static_cast<float>(m_readPos - static_cast<double>(index));
                const uint64_t next = std::min<uint64_t>(index + 1, written - 1);
                const uint64_t s0 = index & kMask;
                const uint64_t s1 = next & kMask;
                // The pitch falls with the speed, the level too (a platter
                // losing speed gets quieter at the end)
                const float level = static_cast<float>(std::min(1.0, m_speed * 3.0));
                tapeL = (m_history[s0 * 2] * (1.0f - frac) + m_history[s1 * 2] * frac) * level;
                tapeR = (m_history[s0 * 2 + 1] * (1.0f - frac) + m_history[s1 * 2 + 1] * frac) *
                        level;
                m_readPos += m_speed;
                m_speed = std::max(0.0, m_speed - speedStep);
                if (m_speed <= 0.0 && m_state == State::Braking) {
                    m_state = State::Held;
                }
            }
            if (m_state == State::Returning) {
                m_fade = std::min(1.0, m_fade + fadeStep);
                const auto live = static_cast<float>(m_fade);
                pStereo[i * 2] = pStereo[i * 2] * live + tapeL * (1.0f - live);
                pStereo[i * 2 + 1] = pStereo[i * 2 + 1] * live + tapeR * (1.0f - live);
                if (m_fade >= 1.0) {
                    m_state = State::Idle;
                    m_speed = 1.0;
                }
            } else {
                pStereo[i * 2] = tapeL;
                pStereo[i * 2 + 1] = tapeR;
            }
        }
    }

  private:
    enum class State { Idle, Braking, Held, Returning };
    // About 2.7 s at 48 kHz: the tape never lags more than half the brake time
    static constexpr uint64_t kCapacity = 1 << 17;
    static constexpr uint64_t kMask = kCapacity - 1;

    std::vector<CSAMPLE> m_history;
    uint64_t m_writePos = 0;
    double m_readPos = 0.0;
    double m_speed = 1.0;
    double m_fade = 0.0;
    State m_state = State::Idle;
};

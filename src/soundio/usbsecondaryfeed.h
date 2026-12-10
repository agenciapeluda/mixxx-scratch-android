#pragma once

// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.33.52: the feed of a USB sound card that does not drive the engine.
//
// When another device is the clock (the phone speaker, Bluetooth, another
// card), the engine hands this card one buffer (256 to 1024 frames) at a time
// and the card asks for 2 ms at a time. With nothing queued in between, the
// queue ran from a whole buffer down to nothing on every cycle, so any delay
// of the engine thread made the card run dry: a hole of silence (a click) in
// the "direct USB audio (28)" counter. The two clocks also drift apart, which
// the old code solved by throwing away a whole buffer.
//
// Now: a small cushion is kept (the card waits until it is filled), the
// cushion grows a little after a run dry and shrinks back after 20 quiet
// seconds, and the drift is followed by playing the audio up to 0.1 % faster
// or slower (a linear interpolation over a block of one transfer: no skipped
// or repeated frame, no step in the signal, 1.7 cents of pitch at most).
//
// Header only and free of Qt so it can be tested on its own (see
// tools/usbsecondaryfeed_test.cpp). Called from the USB event thread only.

#include <algorithm>
#include <cmath>
#include <cstddef>
#include <vector>

template<typename Fifo>
class UsbSecondaryFeed {
  public:
    /// The result of a call to process(), for the counters
    enum class Result { Ok, Priming, RanDry };

    void reset(int sampleRate, int channels, int transferFrames, int engineFrames) {
        m_sampleRate = sampleRate;
        m_channels = channels;
        m_transferFrames = transferFrames;
        m_engineFrames = engineFrames;
        m_extraFrames = 0;
        m_primed = false;
        m_started = false;
        m_trim = 0.0;
        m_accum = 0.0;
        m_windowFrames = 0;
        m_windowMin = 1 << 30;
        m_quietFrames = 0;
        m_scratch.assign(static_cast<size_t>((kMaxBlockFrames + 2) * channels), 0.0f);
    }

    int cushionFrames() const {
        return 2 * m_transferFrames + m_extraFrames;
    }
    double trim() const {
        return m_trim;
    }
    bool primed() const {
        return m_primed;
    }

    /// Fills out[frames * channels] with what the card plays next
    Result process(Fifo* pFifo, float* out, int frames) {
        const size_t outSamples = static_cast<size_t>(frames) * m_channels;
        const int fill = static_cast<int>(pFifo->readAvailable()) / m_channels;

        if (!m_primed) {
            // Wait until the cushion (and, at the start, one engine buffer) is
            // queued; after a run dry the cushion alone, to keep the silence short
            if (fill < cushionFrames() + (m_started ? 0 : m_engineFrames)) {
                std::fill(out, out + outSamples, 0.0f);
                return Result::Priming;
            }
            m_primed = true;
            m_started = true;
            m_windowFrames = 0;
            m_windowMin = 1 << 30;
        }

        // Follow the drift: every quarter second, compare the lowest level of
        // the queue (it is a sawtooth, the low point is what matters) with
        // the cushion and play a little faster or slower to close the gap
        // in about two seconds
        m_windowMin = std::min(m_windowMin, fill);
        m_windowFrames += frames;
        if (m_windowFrames >= m_sampleRate / 4) {
            const double error = static_cast<double>(m_windowMin - cushionFrames());
            m_trim = std::clamp(error / (2.0 * m_sampleRate), -kMaxTrim, kMaxTrim);
            m_windowFrames = 0;
            m_windowMin = 1 << 30;
        }
        int inFrames = frames;
        if (frames >= 2 && frames < kMaxBlockFrames) {
            m_accum += m_trim * frames;
            if (m_accum >= 1.0) {
                inFrames = frames + 1;
                m_accum -= 1.0;
            } else if (m_accum <= -1.0) {
                inFrames = frames - 1;
                m_accum += 1.0;
            }
        }

        const size_t inSamples = static_cast<size_t>(inFrames) * m_channels;
        if (static_cast<int>(pFifo->readAvailable()) < static_cast<int>(inSamples)) {
            // Ran dry: play what there is, then wait for a bigger cushion
            const int haveFrames = static_cast<int>(pFifo->readAvailable()) / m_channels;
            const size_t haveSamples = static_cast<size_t>(haveFrames) * m_channels;
            if (haveSamples > 0) {
                pFifo->read(out, haveSamples);
            }
            std::fill(out + haveSamples, out + outSamples, 0.0f);
            m_primed = false;
            m_extraFrames = std::min(m_extraFrames + std::max(1, m_engineFrames / 4),
                    m_engineFrames);
            m_quietFrames = 0;
            return Result::RanDry;
        }

        if (inFrames == frames) {
            pFifo->read(out, outSamples);
        } else {
            pFifo->read(m_scratch.data(), inSamples);
            // inFrames input frames spread over frames output frames, both
            // ends fixed: the next block starts where this one ended
            const double step = static_cast<double>(inFrames - 1) / (frames - 1);
            for (int i = 0; i < frames; ++i) {
                const double pos = i * step;
                const int k = std::min(static_cast<int>(pos), inFrames - 2);
                const float f = static_cast<float>(pos - k);
                for (int c = 0; c < m_channels; ++c) {
                    const float a = m_scratch[static_cast<size_t>(k) * m_channels + c];
                    const float b = m_scratch[static_cast<size_t>(k + 1) * m_channels + c];
                    out[static_cast<size_t>(i) * m_channels + c] = a + (b - a) * f;
                }
            }
        }

        // 20 quiet seconds: give back what the cushion grew by, a transfer
        // at a time
        m_quietFrames += frames;
        if (m_extraFrames > 0 && m_quietFrames > 20 * m_sampleRate) {
            m_extraFrames = std::max(0, m_extraFrames - m_transferFrames);
            m_quietFrames = 0;
        }
        return Result::Ok;
    }

  private:
    static constexpr int kMaxBlockFrames = 512;
    static constexpr double kMaxTrim = 0.001;

    int m_sampleRate = 48000;
    int m_channels = 2;
    int m_transferFrames = 96;
    int m_engineFrames = 512;
    int m_extraFrames = 0;
    bool m_primed = false;
    bool m_started = false;
    double m_trim = 0.0;
    double m_accum = 0.0;
    int m_windowFrames = 0;
    int m_windowMin = 1 << 30;
    int m_quietFrames = 0;
    std::vector<float> m_scratch;
};
// [AI-generated text, Claude (Anthropic) — end]

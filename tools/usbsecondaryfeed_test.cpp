// Standalone test of soundio/usbsecondaryfeed.h: g++ -O2 -std=c++17 -I src tools/usbsecondaryfeed_test.cpp
#include <cmath>
#include <cstdio>
#include <deque>
#include <random>
#include <vector>

#include "soundio/usbsecondaryfeed.h"

struct MockFifo {
    std::deque<float> q;
    int readAvailable() const { return static_cast<int>(q.size()); }
    int read(float* p, size_t n) {
        n = std::min(n, q.size());
        for (size_t i = 0; i < n; ++i) { p[i] = q.front(); q.pop_front(); }
        return static_cast<int>(n);
    }
    void write(const float* p, size_t n) { q.insert(q.end(), p, p + n); }
};

struct Stats { int dry = 0; int primeBlocks = 0; double maxStep = 0; long zeroRuns = 0; double avgFill = 0; };

// mode 0 = old behaviour (zero fill, drop a whole buffer above 3 buffers), 1 = new
static Stats run(int mode, int engineFrames, double driftPpm, double spikeMs, unsigned seed) {
    const int rate = 44100, ch = 2, transfer = 2 * rate / 1000;
    std::mt19937 rng(seed);
    std::uniform_real_distribution<double> u(0, 1);
    MockFifo fifo;
    UsbSecondaryFeed<MockFifo> feed;
    feed.reset(rate, ch, transfer, engineFrames);
    // time in seconds; producer ticks every engineFrames/rate with jitter, consumer every transfer/(rate*(1+drift))
    double tProd = 0, tCons = 0.0005;  // consumer starts right after the first buffer
    const double engPeriod = static_cast<double>(engineFrames) / rate;
    const double consPeriod = transfer / (rate * (1.0 + driftPpm * 1e-6));
    double phase = 0; const double freq = 220.0;  // sine, fixed amplitude 0.5
    double nextProd = 0;
    Stats st; long blocks = 0; double fillSum = 0;
    std::vector<float> out(transfer * ch);
    float prev[2] = {0, 0}; bool havePrev = false; int zeros = 0;
    std::vector<float> buf(engineFrames * ch);
    const double T = 60.0;
    while (tCons < T) {
        // produce everything due before tCons
        while (nextProd <= tCons) {
            // the engine callback is late sometimes: jitter 0-1.5 ms, rare spikes
            double delay = u(rng) * 0.0015;
            if (u(rng) < 0.01) delay += spikeMs / 1000.0;
            // chunk is written at nextProd + delay; if that is after tCons it arrives later
            if (nextProd + delay > tCons) break;
            for (int i = 0; i < engineFrames; ++i) {
                float s = static_cast<float>(0.5 * std::sin(phase)); phase += 2 * M_PI * freq / rate;
                buf[2 * i] = s; buf[2 * i + 1] = s;
            }
            if (mode == 0 && fifo.readAvailable() > 3 * engineFrames * ch) {
                // old: drop this buffer (phase already advanced -> a jump)
            } else {
                fifo.write(buf.data(), buf.size());
            }
            nextProd += engPeriod;
        }
        fillSum += fifo.readAvailable() / ch; ++blocks;
        if (mode == 0) {
            int got = fifo.read(out.data(), out.size());
            if (got < static_cast<int>(out.size())) { ++st.dry; std::fill(out.begin() + got, out.end(), 0.f); }
        } else {
            auto r = feed.process(&fifo, out.data(), transfer);
            if (r == UsbSecondaryFeed<MockFifo>::Result::RanDry) ++st.dry;
            if (r == UsbSecondaryFeed<MockFifo>::Result::Priming) ++st.primeBlocks;
        }
        for (int i = 0; i < transfer; ++i) {
            float l = out[2 * i];
            if (l == 0.f) ++zeros; else { if (zeros >= 4) ++st.zeroRuns; zeros = 0; }
            if (havePrev && l != 0.f && prev[0] != 0.f) st.maxStep = std::max(st.maxStep, (double)std::fabs(l - prev[0]));
            prev[0] = l; havePrev = true;
        }
        tCons += consPeriod;
    }
    st.avgFill = fillSum / blocks;
    return st;
}

int main() {
    const int engines[] = {256, 512};
    const double drifts[] = {0, 150, -300, 500};
    int bad = 0;
    for (int eng : engines) for (double d : drifts) for (double spike : {4.0, 9.0}) {
        Stats o = run(0, eng, d, spike, 7), n = run(1, eng, d, spike, 7);
        std::printf("buf %4d drift %+5.0f ppm spikes %.0f ms | old dry %4d | new dry %3d prime blocks %4d zeroRuns %2ld maxStep %.3f avg fill %.0f\n",
                    eng, d, spike, o.dry, n.dry, n.primeBlocks, n.zeroRuns, n.maxStep, n.avgFill);
        // sine of 220 Hz at 0.5 has a max natural step of 0.5*2*pi*220/44100 = 0.0157
        if (n.maxStep > 0.05) { std::printf("  STEP TOO BIG\n"); ++bad; }
        if (spike <= 4.0 && n.dry > 3) { std::printf("  TOO MANY DRY\n"); ++bad; }
    }
    return bad;
}

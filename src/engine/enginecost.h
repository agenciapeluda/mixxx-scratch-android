#pragma once

#include <array>
#include <atomic>
#include <QString>
#include <chrono>

// [AI-generated text, Claude (Anthropic) — start]
// Cutlab 1.33.53: how long each deck takes inside the engine callback, so the
// "Audio late" line can say which deck eats the time. The engine thread only
// adds to relaxed atomics (no lock, no allocation); the log reads and clears
// them every 5 s. Slot 0 = anything that is not a deck, 1..4 = decks 1..4.
namespace mixxx {
namespace enginecost {

constexpr int kSlots = 5;

struct Slot {
    std::atomic<int> sumUs{0};
    std::atomic<int> worstUs{0};
    std::atomic<int> count{0};
};

inline std::array<Slot, kSlots>& slots() {
    static std::array<Slot, kSlots> s;
    return s;
}

// The slot of a group like "[Channel3]" (no allocation)
inline int slotOf(const QString& group) {
    const int n = group.size();
    if (n == 10 && group.startsWith(QLatin1String("[Channel"))) {
        const int d = group.at(8).unicode() - '0';
        if (d >= 1 && d <= 4) {
            return d;
        }
    }
    return 0;
}

inline void add(int slot, std::chrono::steady_clock::duration took) {
    const int us = static_cast<int>(
            std::chrono::duration_cast<std::chrono::microseconds>(took).count());
    Slot& s = slots()[slot];
    s.sumUs.fetch_add(us, std::memory_order_relaxed);
    s.count.fetch_add(1, std::memory_order_relaxed);
    int worst = s.worstUs.load(std::memory_order_relaxed);
    while (us > worst &&
            !s.worstUs.compare_exchange_weak(worst, us, std::memory_order_relaxed)) {
    }
}

} // namespace enginecost
} // namespace mixxx
// [AI-generated text, Claude (Anthropic) — end]

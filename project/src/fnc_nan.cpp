// Names the places in the game's code that get a number that isn't one (NaN).
//
// One such number spreads through the physics and the animation until the boxers and the ropes
// are gone (docs/HOW_IT_WORKS.md, "Faults we have seen"). The recompiler has every vrsqrtefp
// call this when its input is already broken (patches/fisticuffs/zero-length.patch), so the
// first new line in the log is close to where it began. Each place is named once.

#include <atomic>
#include <cstdint>

#include <rex/logging.h>

extern "C" void fnc_note_nan(uint32_t address) {
  constexpr uint32_t kMost = 32;
  static std::atomic<uint32_t> places[kMost];
  for (auto& place : places) {
    uint32_t known = place.load(std::memory_order_relaxed);
    if (known == address) {
      return;
    }
    if (!known && place.compare_exchange_strong(known, address, std::memory_order_relaxed)) {
      REXLOG_WARN("[FNC-NAN] a broken number reached {:08X}", address);
      return;
    }
    if (known == address) {
      return;
    }
  }
}

// Game-specific function overrides for Fight Night Champion (default.xex v0.0.0.3 with
// title update 2, v0.0.2.3; media 2DC50868). Addresses are only valid for that executable.
//
// Recompiled functions are weak symbols; defining one here replaces it, and
// __imp__<name> is always the original.

#include <chrono>
#include <thread>

#include <rex/cvar.h>
#include <rex/logging.h>
#include <rex/memory/utils.h>
#include <rex/ppc.h>

// Where title update 2 has the functions that FNCReborn-TU2 has no address for: found on the
// PC by tools/find_moved.py. Build 32 can have the addresses here instead.
#include "moved_functions.h"

#define FNC_JOIN_(a, b) a##b
#define FNC_JOIN(a, b) FNC_JOIN_(a, b)
#define FNC_GPU_WAIT FNC_JOIN(sub_, FNC_GPU_WAIT_ADDRESS)
#define FNC_GPU_WAIT_ORIGINAL FNC_JOIN(__imp__sub_, FNC_GPU_WAIT_ADDRESS)
#define FNC_NEW_SURFACE FNC_JOIN(sub_, FNC_NEW_SURFACE_ADDRESS)
#define FNC_NEW_SURFACE_ORIGINAL FNC_JOIN(__imp__sub_, FNC_NEW_SURFACE_ADDRESS)
#define FNC_TEXT_(a) #a
#define FNC_TEXT(a) FNC_TEXT_(a)

REXCVAR_DEFINE_DOUBLE(fnc_frame_rate, 60.0, "Game",
                      "Frame rate cap. The retail game runs at 30. Set 30 to restore it.");

// ---------------------------------------------------------------------------
// 60 FPS.
// sub_827C9378 builds one of the game's fixed-rate frame timers; f1 = rate in Hz,
// which a helper turns into a tick period (timebase / rate). The game makes
// exactly two, each once:
//   sub_822A9540 -> 30 Hz (constant 0x82008574), returns to 0x822A9564  <- changed
//   sub_822AA530 -> 60 Hz, returns to 0x822AA558  <- untouched
// The community "Unlock FPS" patch for TU2 (illusion, xenia-canary/game-patches)
// raises the same 30.0 constant.
// ---------------------------------------------------------------------------
extern "C" void __imp__sub_827C9378(PPCContext& __restrict ctx, uint8_t* base);
extern "C" void sub_827C9378(PPCContext& __restrict ctx, uint8_t* base) {
  if (ctx.lr == 0x822A9564 && ctx.f1.f64 == 30.0) {
    REXLOG_INFO("[FNC-MOVED] GPU wait " FNC_TEXT(FNC_GPU_WAIT_ADDRESS) ", surfaces " FNC_TEXT(
        FNC_NEW_SURFACE_ADDRESS));
    double rate = REXCVAR_GET(fnc_frame_rate);
    if (rate >= 10.0 && rate <= 240.0 && rate != 30.0) {
      REXLOG_INFO("[FNC-60FPS] frame timer 30 Hz -> {:.0f} Hz (fnc_frame_rate)", rate);
      ctx.f1.f64 = rate;
    } else {
      REXLOG_INFO("[FNC-60FPS] frame timer left at 30 Hz (fnc_frame_rate = {})", rate);
    }
  }
  __imp__sub_827C9378(ctx, base);
}

// ---------------------------------------------------------------------------
// GPU waits without spinning.
// sub_82CE41A8 (its address in the disc version) is one step of the game's Direct3D wait loops (a fence the GPU
// has to pass, and five more callers of the same kind): a few no-op pause
// instructions, a look at what the GPU has written back, and after a while a
// fallback (sub_82CF4A08). It returns 1 to keep waiting, 0 to stop. The loops
// call it back to back, so a thread waiting for the emulated GPU keeps a big
// core at full load (about 60% of the render thread in the ring), which also
// heats the phone and lowers the clocks of every other thread.
// After the first steps of a wait, sleep briefly between steps instead.
// ---------------------------------------------------------------------------
REXCVAR_DEFINE_BOOL(fnc_gpu_wait_sleep, true, "Game",
                    "Sleep between the steps of the game's GPU wait loops instead of spinning");

extern "C" void FNC_GPU_WAIT_ORIGINAL(PPCContext& __restrict ctx, uint8_t* base);
extern "C" void FNC_GPU_WAIT(PPCContext& __restrict ctx, uint8_t* base) {
  FNC_GPU_WAIT_ORIGINAL(ctx, base);
  if (ctx.r3.u32 == 0 || !REXCVAR_GET(fnc_gpu_wait_sleep)) {
    return;
  }
  // Steps less than 1 ms apart belong to the same wait; short waits stay
  // spinning so they end as soon as the GPU is there.
  constexpr int kSpinSteps = 32;
  thread_local auto last_step = std::chrono::steady_clock::time_point{};
  thread_local int steps = 0;
  auto now = std::chrono::steady_clock::now();
  steps = now - last_step < std::chrono::milliseconds(1) ? steps + 1 : 0;
  last_step = now;
  if (steps >= kSpinSteps) {
    std::this_thread::sleep_for(std::chrono::microseconds(50));
    last_step = std::chrono::steady_clock::now();
  }
}

#if defined(__ANDROID__)
REXCVAR_DEFINE_BOOL(fnc_msaa, false, "Game", "Use the game's original multisample antialiasing")
    .lifecycle(rex::cvar::Lifecycle::kInitOnly);

// sub_82CD9B08 in the disc version. Every D3D surface the game makes, render targets and the default colour and
// depth buffers alike, comes through this one allocator with its sample count
// in r6 (0 = single sample, 1 = 2x, 2 = 4x). Asking for single sample here means
// no multisampled image exists at all, so there is no MSAA pass or resolve
// afterwards, and the surface the game gets back describes what it really has:
// the EDRAM ownership word, the strip layout and the resolves are all derived
// from this object rather than from a constant.
extern "C" void FNC_NEW_SURFACE_ORIGINAL(PPCContext& __restrict ctx, uint8_t* base);
extern "C" void FNC_NEW_SURFACE(PPCContext& __restrict ctx, uint8_t* base) {
  if (!REXCVAR_GET(fnc_msaa) && (ctx.r6.u32 == 1 || ctx.r6.u32 == 2)) {
    static uint32_t logged = 0;
    if (logged < 3) {
      ++logged;
      REXLOG_INFO("[FNC-MSAA] surface requested with {}x MSAA, using single sample",
                  uint32_t(1) << uint32_t(ctx.r6.u32));
    }
    ctx.r6.u64 = 0;
  }
  FNC_NEW_SURFACE_ORIGINAL(ctx, base);
}
#endif

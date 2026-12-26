# ABX motion prototype: results

Throwaway prototype. Build with `./build.sh` (swiftc, Swift 5 mode, AppKit + QuartzCore, no packages).

## What was run

- `./build.sh`: compiled cleanly, no warnings printed.
- `./bin/abx --unit` (inside the sandbox): exit 0, output below.
- `./bin/abx --selftest out-selftest.json` (sandbox disabled, needs the window server): exit 0.
- `./bin/abx --overlay out-overlay.png` (sandbox disabled): exit 0, wrote a 900x520 PNG. Viewed it: verdict headline "11 of 12, p = 0.003. You can tell.", faint A (orange) and B (cyan) squares above/below the track, progress plot, dashed marker "largest gap 75.4 pt at 100 ms", fields and status line below.
- Not run: interactive mode (keys, typing in the fields, restart). No one drove the keyboard.

## `--unit` output (exact)

```
PASS parse .spring(response: 0.35, dampingFraction: 0.8)  [spring(response: 0.35, dampingFraction: 0.8)]
PASS parse spring(0.35, 0.8)  [spring(response: 0.35, dampingFraction: 0.8)]
PASS parse cubic-bezier(0.25, 0.1, 0.25, 1) 300ms  [cubic-bezier(0.25, 0.1, 0.25, 1.0) 0.3s]
PASS parse cubic-bezier(.4,0,.2,1) 0.3s  [cubic-bezier(0.4, 0.0, 0.2, 1.0) 0.3s]
PASS parse linear 250ms  [linear 0.25s]
PASS parse ease 300ms  [cubic-bezier(0.25, 0.1, 0.25, 1.0) 0.3s]
PASS parse ease-in-out 0.3s  [cubic-bezier(0.42, 0.0, 0.58, 1.0) 0.3s]
PASS parse .easeInOut(duration: 0.3)  [cubic-bezier(0.42, 0.0, 0.58, 1.0) 0.3s]
PASS parse rejects garbage
PASS parse rejects spring(0, 0.8)
PASS parse rejects bezier x out of range
PASS spring(0.35, 0.8) progress(0) == 0
PASS spring(0.35, 0.8) tends to 1
PASS spring(0.35, 0.8) overshoot peak  [peak 1.0151646198645465 expected 1.0151646198645465]
PASS spring(0.35, 0.8) scan max <= analytic peak  [scan 1.015164349221765]
PASS spring(0.3, 0.8) progress(0) == 0
PASS spring(0.3, 0.8) tends to 1
PASS spring(0.3, 0.8) overshoot peak  [peak 1.0151646198645465 expected 1.0151646198645465]
PASS spring(0.3, 0.8) scan max <= analytic peak  [scan 1.0151646198645465]
PASS spring(0.5, 0.3) progress(0) == 0
PASS spring(0.5, 0.3) tends to 1
PASS spring(0.5, 0.3) overshoot peak  [peak 1.3723261049265865 expected 1.3723261049265865]
PASS spring(0.5, 0.3) scan max <= analytic peak  [scan 1.37232595583165]
PASS spring(0.4, 0.95) progress(0) == 0
PASS spring(0.4, 0.95) tends to 1
PASS spring(0.4, 0.95) overshoot peak  [peak 1.0000706274837543 expected 1.0000706274837543]
PASS spring(0.4, 0.95) scan max <= analytic peak  [scan 1.0000706254239684]
PASS spring critical matches limit of underdamped
PASS spring overdamped monotone, no overshoot, tends to 1
PASS settleTime spring(response: 0.35, dampingFraction: 0.8)  [settle 0.47300000000000003s]
PASS settleTime spring(response: 0.3, dampingFraction: 0.8)  [settle 0.405s]
PASS bezier 0,0,1,1 == t/duration  [max err 4.048150703539477e-13]
PASS ease at half time ~ 0.8024  [0.802403387584857]
PASS bezier endpoints
PASS linear curve
PASS binomial 12 of 12 == 1/4096
PASS binomial 9 of 12 ~ 0.0730  [0.072998046875]
PASS binomial 6 of 12 ~ 0.6128  [0.61279296875]
PASS session verdict 11 of 12
PASS session verdict text  [11 of 12, p = 0.003. You can tell.]
PASS voided trial excluded from verdict
PASS verdict text guessing
PASS fresh session balanced, 12 trials
PASS frame log: clean run has no drops
PASS frame log: one skipped frame flagged once
PASS frame log: 1.4x gap is not a drop
PASS gap analysis identical curves -> 0
PASS gap analysis 0.35 vs 0.30 > 0  [75.43 pt at 100 ms]
ALL PASS
```

## `--selftest` summary

Display: LG ULTRAWIDE, nominal 160 Hz, backing scale 1.
Median display-link refresh interval: 6.2515 ms (160 Hz).

| play | label | frames | dropped | max gap ms | mean gap ms | max abs progress diff |
|---|---|---|---|---|---|---|
| 1 | A | 77 | 0 | 6.252 | 6.252 | 1.1e-16 |
| 2 | B | 66 | 0 | 6.252 | 6.251 | 1.1e-16 |
| 3 | X | 66 | 0 | 6.252 | 6.251 | 1.1e-16 |
| 4 | A | 77 | 0 | 6.252 | 6.252 | 1.1e-16 |
| 5 | B | 66 | 0 | 6.252 | 6.251 | 1.1e-16 |
| 6 | X | 77 | 0 | 6.252 | 6.252 | 1.1e-16 |
| 7 | A | 77 | 0 | 6.252 | 6.252 | 1.1e-16 |
| 8 | B | 66 | 0 | 6.252 | 6.251 | 1.1e-16 |
| 9 | X | 66 | 0 | 6.252 | 6.251 | 1.1e-16 |

Stall probe (main thread blocked 40 ms mid-play on spec A): {"droppedFrames": 1, "frameCount": 70, "maxGapMs": 47.06054157577455, "stallMs": 40}. So the detector does fire on a real missed callback (47 ms gap vs 6.25 ms interval).

Raw JSON: `out-selftest.json`.

## Fragile or unverified

- Timestamps are the display link's `targetTimestamp`, i.e. when the frame is scheduled to be shown. The log cannot see whether WindowServer actually presented it. A drop is detected only if the callback is late or skipped. A late commit that still lands in a later vsync is invisible here.
- The gaps are uniform to under a microsecond (6.2515 ms every time) because target timestamps come from an idealised vsync clock. Only the stall probe shows the detector can fire; no other failure mode was tried (heavy CPU load, window occluded, display sleep, ProMotion rate changes).
- "Max abs progress diff" (about 1e-16) compares the value read back from `CALayer.position` with the analytic value. It validates the formula and the layer round trip, not what the compositor drew.
- I asked for a 60-120 Hz range via `preferredFrameRateRange` but the link ran at 160 Hz (the external display's rate). The range hint did not cap it.
- Refresh interval for drop detection is the median of (targetTimestamp - timestamp) over the play, not `NSScreen`. On a variable-rate display this could be wrong if the rate changes mid-play.
- Keys use a local key-down monitor and are ignored while a text field is being edited (press Return to give focus back to the stage). Untested by hand.
- X may be played once per trial, and again only after a dropped frame (per the brief). Answering while the last X play had a drop voids the trial; voided trials are excluded from the verdict.
- Editing a spec mid-session is allowed and not guarded; the overlay uses whatever the fields hold at verdict time.
- The overlay's frame spacing uses the last measured refresh interval; with 6.25 ms frames the strobe strip is dense near the ends and reads as smears, not discrete squares.
- Window forced `.floating` in the two scripted modes so the display link is not throttled by occlusion.

# Can the exact easing of a UI animation be recovered from compressed video pixels?

Short answer, on synthetic H.264 clips: yes, for position and scale animations, to well inside the target. For a low-contrast fade, only roughly. Every number below is pasted from `out/table.md`, produced by one clean run of `./run.sh` (bin/ and out/ deleted first, exit code 0).

Important scope limit: the clips are rendered by `gen.swift` from the same spring/bezier formulas that `measure.swift` fits. Both were written by the same author. The test proves the pipeline recovers parameters it was given through a real H.264 encode/decode. It does not prove that the spring formula matches what SwiftUI actually does, and it says nothing about real screen recordings (see "Fragile" below).

## Files

- `gen.swift` synthetic clip generator (AVAssetWriter, H.264, 600x1300, scene = gradient + 8 text rows + moving element)
- `measure.swift` the instrument (AVAssetReader, probe line, kymograph, edge tracking, three fits, JSON)
- `report.swift` compares measure's JSON with the truth listed in `out/manifest.txt` and prints the tables
- `run.sh` builds all three, renders and measures the clips, prints the tables (also saved as `out/table.md`)
- `out/NN.mov`, `NN.json`, `NN-samples.csv`, `NN-kymo.png`, `NN-kymo-overlay.png` per clip

## How to run

`./run.sh` from this folder. It must run outside the Claude Code shell sandbox: the sandbox blocks VideoToolbox, so inside it AVAssetWriter fails with "Cannot Encode" (-11834) and AVAssetReader with "Cannot Decode" (-12911). Compilation alone works inside the sandbox. I ran `gen`, `measure` and `run.sh` with the sandbox disabled; nothing outside this folder was written.

Probe lines (video pixels, pixel centres at integer coordinates, origin top left):

- slide: vertical at x=300 from y=1299.5 (the bottom frame edge, where the sheet enters) up to y=100. Starting exactly on the frame edge makes "sheet not yet visible" equal the line origin, so the initial plateau is the true start position. y=100 leaves room above the y=400 rest position for overshoot (the 0.45 damping clip peaks near y=215). Clip 17 uses x=520 instead, away from the grabber and sheet text.
- scale: vertical at x=300 from y=400 to y=900 (element edges sweep from y=542/758 at 0.6 scale to 470/830 at rest, plus overshoot, crossing static row separators).
- fade: vertical at x=300 from y=480 to y=820, inside the panel.

## Method

- Every frame is decoded with its real presentation timestamp (relative to the first frame). Luma is sampled along the line with bilinear interpolation, one sample per pixel. Rows of those profiles form the kymograph (`-kymo.png`; `-kymo-overlay.png` adds the tracked edge in red and the winning model's curve in green).
- position: template matching, not gradient following. The first frame gives the background profile, the last frame gives the sheet's appearance below its edge (grabber, text lines, edge). Per frame, the edge position is the shift that best reproduces the profile (integer search over the whole line, golden-section refinement to sub-pixel). Static text edges never compete because they are part of the background model. I chose this over gradient tracking because the edge moves up to 114 px per frame at 60 fps (clip 04) and 159 px at 30 fps (clip 10), which defeats continuity tracking. I did not build or benchmark the gradient tracker, so I cannot say how it would have scored.
- scale: the pair of opposite-sign gradient peaks that is strongest in the last frame is followed backwards frame by frame (search radius max(8, 2 x previous per-frame step + 5) px, parabola sub-pixel); value = separation.
- opacity: mean luma of the line.
- Normalisation: start and end plateaus are medians of the first and last stretches within max(0.4 % of range, 4 sigma of the frame-to-frame noise). u = (v - v_start) / (v_end - v_start).
- Fits (own Nelder-Mead, multi-start with restarts, bounds by clamping): spring (t0, response, damping), cubic bezier (t0, duration, x1, y1, x2, y2; x in [0,1], y in [-1.5, 3]), linear (t0, duration). Winner: linear by default; spring or bezier replaces the current winner only if its RMSE is lower by more than 20 % and by more than 0.0005 in absolute u. The absolute floor is my addition; without it, noise-level differences could pick the 6-parameter model.

## Results

### Truth versus recovered (spring parameters always taken from the spring fit)

| # | clip | winner | family ok | start err (ms) | response fit | response err % | damping fit | damping err |
|---|---|---|---|---|---|---|---|---|
| 01 | slide spring r=0.50 z=0.80 | spring | yes | -0.0 | 0.5000 | 0.01 | 0.8000 | -0.0000 |
| 02 | slide spring r=0.35 z=0.60 | spring | yes | -0.0 | 0.3500 | 0.00 | 0.6000 | -0.0000 |
| 03 | slide spring r=0.55 z=0.825 | spring | yes | -0.0 | 0.5500 | 0.01 | 0.8250 | -0.0000 |
| 04 | slide spring r=0.30 z=1.00 | spring | yes | -0.0 | 0.3000 | 0.00 | 1.0000 | -0.0000 |
| 05 | slide spring r=0.60 z=0.45 | spring | yes | -0.0 | 0.6000 | 0.00 | 0.4500 | 0.0000 |
| 06 | slide bezier 0.25 0.1 0.25 1.0 d=0.35 | bezier | yes | 0.1 (winner) | - | - | - | - |
| 07 | slide bezier 0.42 0 0.58 1 d=0.40 | bezier | yes | -0.1 (winner) | - | - | - | - |
| 08 | slide linear d=0.30 | linear | yes | -0.0 (winner) | - | - | - | - |
| 09 | slide spring r=0.50 z=0.80 (120fps) | spring | yes | -0.0 | 0.5001 | 0.02 | 0.7999 | -0.0001 |
| 10 | slide spring r=0.50 z=0.80 (30fps) | spring | yes | -0.0 | 0.5000 | 0.01 | 0.8000 | -0.0000 |
| 11 | scale spring r=0.40 z=0.55 | spring | yes | 0.0 | 0.3997 | -0.08 | 0.5503 | 0.0003 |
| 12 | fade bezier 0.42 0 0.58 1 d=0.30 | bezier | yes | 5.7 (winner) | - | - | - | - |
| 13 | slide spring r=0.50 z=0.80 (start=0.5083) | spring | yes | -0.0 | 0.5000 | 0.01 | 0.8000 | -0.0000 |
| 14 | slide spring r=0.50 z=0.80 (400kbps) | spring | yes | -0.0 | 0.5001 | 0.03 | 0.7999 | -0.0001 |
| 15 | slide spring r=0.35 z=0.60 (400kbps) | spring | yes | 0.0 | 0.3500 | -0.01 | 0.6001 | 0.0001 |
| 16 | slide bezier 0.42 0 0.58 1 d=0.40 (400kbps) | bezier | yes | -0.1 (winner) | - | - | - | - |
| 17 | slide spring r=0.50 z=0.80 (probe x520) | spring | yes | -0.0 | 0.5000 | 0.01 | 0.7999 | -0.0001 |
| 18 | slide spring r=0.35 z=0.60 (100kbps, scrim=0.5) | spring | yes | -0.0 | 0.3500 | -0.00 | 0.6002 | 0.0002 |
| 19 | slide spring r=0.50 z=0.80 (drop=0.25) | spring | yes | -0.0 | 0.5000 | 0.01 | 0.8000 | -0.0000 |
| 20 | fade spring r=0.35 z=1.00 | spring | yes | -0.8 | 0.3624 | 3.54 | 0.9494 | -0.0506 |
| 21 | scale spring r=0.40 z=0.55 (400kbps) | spring | yes | 0.0 | 0.3992 | -0.19 | 0.5513 | 0.0013 |
| 22 | fade spring r=0.35 z=1.00 (light panel) | spring | yes | 0.1 | 0.3497 | -0.09 | 0.9998 | -0.0002 |

### Fit quality, curve match and cost

| # | frames | fps | travel | RMSE spring | RMSE bezier | RMSE linear | winner RMSE | max abs diff winner (100 pts) | max abs diff bezier fit (100 pts) | measure time (s) |
|---|---|---|---|---|---|---|---|---|---|---|
| 01 | 150 | 60.0 | 899.992 px | 0.00000 | 0.00212 | 0.01291 | 0.00000 | 0.0000 | 0.0119 | 0.48 |
| 02 | 150 | 60.0 | 899.991 px | 0.00001 | 0.00282 | 0.01878 | 0.00001 | 0.0000 | 0.0163 | 0.46 |
| 03 | 150 | 60.0 | 899.993 px | 0.00001 | 0.00204 | 0.01445 | 0.00001 | 0.0000 | 0.0196 | 0.47 |
| 04 | 150 | 60.0 | 899.991 px | 0.00000 | 0.00112 | 0.01698 | 0.00000 | 0.0000 | 0.0115 | 0.47 |
| 05 | 150 | 60.0 | 899.975 px | 0.00001 | 0.00655 | 0.05232 | 0.00001 | 0.0000 | 0.0592 | 0.48 |
| 06 | 150 | 60.0 | 899.993 px | 0.00161 | 0.00002 | 0.01536 | 0.00002 | 0.0001 | 0.0001 | 0.46 |
| 07 | 150 | 60.0 | 899.993 px | 0.01134 | 0.00001 | 0.00840 | 0.00001 | 0.0001 | 0.0001 | 0.46 |
| 08 | 150 | 60.0 | 899.992 px | 0.01443 | 0.00002 | 0.00002 | 0.00002 | 0.0000 | 0.0001 | 0.53 |
| 09 | 300 | 120.0 | 899.991 px | 0.00002 | 0.00206 | 0.01301 | 0.00002 | 0.0000 | 0.0134 | 0.68 |
| 10 | 75 | 30.0 | 899.993 px | 0.00001 | 0.00153 | 0.01267 | 0.00001 | 0.0000 | 0.0149 | 0.35 |
| 11 | 150 | 60.0 | 144.041 px | 0.00022 | 0.00363 | 0.02636 | 0.00022 | 0.0003 | 0.0430 | 0.38 |
| 12 | 150 | 60.0 | 0.154 luma | 0.01069 | 0.00262 | 0.00669 | 0.00262 | 0.0195 | 0.0195 | 0.37 |
| 13 | 150 | 60.0 | 899.991 px | 0.00001 | 0.00186 | 0.01303 | 0.00001 | 0.0000 | 0.0134 | 0.47 |
| 14 | 150 | 60.0 | 899.992 px | 0.00003 | 0.00213 | 0.01291 | 0.00003 | 0.0000 | 0.0119 | 0.45 |
| 15 | 150 | 60.0 | 899.993 px | 0.00004 | 0.00282 | 0.01877 | 0.00004 | 0.0001 | 0.0164 | 0.44 |
| 16 | 150 | 60.0 | 899.995 px | 0.01134 | 0.00003 | 0.00839 | 0.00003 | 0.0003 | 0.0003 | 0.46 |
| 17 | 150 | 60.0 | 899.992 px | 0.00003 | 0.00213 | 0.01291 | 0.00003 | 0.0000 | 0.0119 | 0.46 |
| 18 | 150 | 60.0 | 900.000 px | 0.00005 | 0.00282 | 0.01876 | 0.00005 | 0.0001 | 0.0164 | 0.47 |
| 19 | 113 | 60.0 | 899.995 px | 0.00001 | 0.00156 | 0.01221 | 0.00001 | 0.0000 | 0.0178 | 0.41 |
| 20 | 150 | 60.0 | 0.154 luma | 0.00336 | 0.00360 | 0.01649 | 0.00336 | 0.0115 | 0.0177 | 0.38 |
| 21 | 150 | 60.0 | 144.127 px | 0.00047 | 0.00366 | 0.02620 | 0.00047 | 0.0010 | 0.0426 | 0.39 |
| 22 | 150 | 60.0 | 0.791 luma | 0.00090 | 0.00175 | 0.01833 | 0.00090 | 0.0006 | 0.0134 | 0.39 |

### Non-spring clips: recovered parameters of the true family

| # | clip | truth | recovered |
|---|---|---|---|
| 06 | slide bezier 0.25 0.1 0.25 1.0 d=0.35 | (0.25, 0.1, 0.25, 1.0) dur 0.35 start 0.5000 | (0.251, 0.102, 0.252, 0.995) dur 0.3476 start 0.5001 |
| 07 | slide bezier 0.42 0 0.58 1 d=0.40 | (0.42, 0, 0.58, 1) dur 0.40 start 0.5000 | (0.420, 0.000, 0.581, 0.996) dur 0.3990 start 0.4999 |
| 08 | slide linear d=0.30 | dur 0.30 start 0.5000 | dur 0.3000 start 0.5000 |
| 12 | fade bezier 0.42 0 0.58 1 d=0.30 | (0.42, 0, 0.58, 1) dur 0.30 start 0.5000 | (0.388, 0.000, 0.639, 0.875) dur 0.2645 start 0.5057 |
| 16 | slide bezier 0.42 0 0.58 1 d=0.40 (400kbps) | (0.42, 0, 0.58, 1) dur 0.40 start 0.5000 | (0.421, 0.000, 0.584, 0.979) dur 0.3951 start 0.4999 |

Spring clips at 60 fps, default bitrate, position and scale modes, no stress options: worst response error 0.08 %, worst damping error 0.0003 (targets 3 % and 0.03).

Reading the tables:

- Truth families: spring clips 01-05, 09-11, 13-15, 17-22; bezier 06, 07, 12, 16; linear 08. The right family won on all 22 clips (column "family ok").
- Target (response within 3 %, damping within 0.03 on the 60 fps spring clips) is met by a wide margin on slide and scale: worst 0.08 % and 0.0003 at default bitrate. The stress variants (400 kbps, 100 kbps plus scrim, 25 % dropped frames, probe at x=520) are all within 0.19 % and 0.0013.
- Start time: the sub-frame start 0.5083 (clip 13) is recovered to within 0.1 ms; non-frame-aligned t0 is handled because t0 is a free fit parameter and the plateau frames before it are part of the fit.
- Bezier clips: control points come back within about 0.02 on slide clips (06, 07, 16; worst is y2 0.979 versus 1.0 on clip 16 at 400 kbps) and the 100-point curve difference is at most 0.0003. The curve is what is identifiable, not the control points (see clip 12).
- Fits of the wrong family are clearly worse on slide clips, so the 20 % rule is not close to being tested there (e.g. clip 06: spring RMSE 0.00161 versus bezier 0.00002).

## Where the target was missed and why

Clip 20 (fade, dark panel, spring r=0.35 z=1.0): response +3.54 %, damping -0.0506. Clip 12 (fade, bezier): fitted control points (0.388, 0, 0.639, 0.875) versus truth (0.42, 0, 0.58, 1), curve difference 0.0195, start +5.7 ms.

Investigation:

- The measured quantity is the mean luma of the line, and the panel is dark on a dark background, so the whole fade spans only 0.154 luma (about 39 of 255 code levels). One code level of codec quantisation in the flat panel is therefore about 2.5 % of the progress. `out/20-samples.csv` shows it: u is jagged near the end (0.9939 at t=0.817, a dip to 0.9686 at 0.833, 0.9939 to 0.9942 from 0.850 to 0.900, then a jump to 1.0000 at 0.917), which is the size of one or two code levels.
- It is not a bitrate problem. Ad hoc runs of the same fade clip at 4, 20 and 60 Mbps gave damping between 0.946 and 0.949 and response between 0.362 and 0.365 (essentially unchanged; these runs are not part of run.sh and their outputs were not kept).
- Check that it is contrast: clip 22 is the same fade with a white panel (travel 0.791 luma, five times larger). It recovers response 0.3497 (-0.09 %) and damping 0.9998. run.sh includes this clip.
- I changed nothing in the method because of this. The limit is physical: opacity resolution is the contrast of the element in code levels, divided into the 8-bit quantisation of the codec.

During development the only method changes were the noise-aware plateau tolerance (the first version used a plain fraction of the range, which was too tight for the noisy opacity data) and the absolute RMSE floor in model selection. The slide and scale spring fits met the target without further tuning.

## Timing

`measure` wall time per clip, including decode, kymograph PNGs and all three fits: 0.35 s (75 frames) to 0.68 s (300 frames); 0.37-0.53 s for the 150-frame clips (column "measure time"). `gen` took 0.43 s wall for a 150-frame clip (one sample).

## Fragile / not tested

- Synthetic scene only: rigid sheet, perfectly static background, no motion blur, no display scaling, no content that changes during the animation. Real recordings have none of these guarantees.
- Timestamps are taken as truth. On a real device the PTS of a recorded frame is not necessarily the time the animation was rendered (frame pacing jitter, duplicated frames). Pixels cannot correct that. My dropped-frame test (clip 19) only removes frames; it does not jitter timestamps.
- The position tracker needs the animation to be finished and the element static in the last frame, and the element absent from the probe line in the first frame. It needs the moving element's appearance to stay constant. An animation that starts at t=0, or content that loads in during the motion, breaks the template.
- Contrast: scrim 0.5 on a white sheet over a dark background was harmless without any gain compensation, because the white/dark step dominates. A light sheet on a light background was not tried and probably degrades.
- The scale tracker assumes two opposite-sign edges and picks them from the strongest pair in the last frame. Tracking uses a local window; a fast scale at low fps, or a bright text glyph crossing the probe near an edge, was not tested.
- Opacity accuracy is limited by contrast as described above; bezier control points of a fade are not recoverable at this noise level, only the curve to about 2 %.
- Spring model: zero initial velocity, fixed endpoints. Interrupted or velocity-carrying springs are not modelled. A critically damped spring and a CSS ease-out are similar curves; they are separated here only because the noise is about 1e-5. With fade-level noise (0.003) that separation would be much less certain.
- The generator disables frame reordering and the reader returns presentation order; clips with B-frames were not tested. Track rotation (preferredTransform), HDR and non-BGRA paths are ignored. Luma is computed from decoded BGRA with Rec. 601 weights.
- The bitrate setting is only an average-bitrate hint to the encoder. Clip 18 ("100 kbps") came out at 56 KB over 2.5 s, about 180 kbps, and clips 14/15/16/21 ("400 kbps") at 119-122 KB, about 390 kbps.
- Clip 05 (response 0.6, damping 0.45) overshoots to about y=215 on screen; a shorter probe line would have clipped the peak without warning.

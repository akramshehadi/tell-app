# Tell app, layer 2: the designed screens

The model, stage and sound engine exist (`docs/ENGINE_SPEC.md`, `Sources/Tell`). This layer replaces the temporary `RootView` with the real screens. Behaviour comes from `docs/APP_SPEC.md`. Looks come from `design/final/` (SwiftUI mockup sources and `out/*.png`): open the PNGs and match them. Port `design/final/Theme.swift` and the useful parts of `Kit.swift` into `Sources/Tell/UI/`; do not import from `design/`.

Where this file and the mockups disagree, this file wins. Where `APP_SPEC.md` and the mockups disagree about behaviour, `APP_SPEC.md` wins.

## Rules for every screen

- Flat. No shadows, no gradients, no materials, no rounded cards. Corner radius 0 except the stimulus object (4 pt) and keycap hints (3 pt).
- Colours only from `Theme`. Vermilion means the unknown or the finding and nothing else. Amber and blue appear only on result screens.
- Helvetica Neue for all text (Bold display, Medium and Regular text). SF Mono for specs and numbers, with tabular figures. Shortcut hints (`⇧⌘C`) are set in SF Pro 11 pt medium at 60% opacity, not SF Mono.
- The 12-column grid: 48 pt side margins, 24 pt gutters, 8 pt unit. Edges of things line up with column edges. Check this in screenshots.
- Layout must hold from 860x640 to full screen on a 3440x1440 display. Content has a maximum width of 1400 pt and is centred beyond that. On short windows the least important block gives way first (the footnote line, then the curve plot's height). Nothing may overlap or clip at the minimum size.
- Light and dark both designed, following the system appearance, switching live.
- The window uses a transparent full-size-content title bar so the paper runs to the top edge; the header row (TELL / screen name / context) sits level with the traffic lights' row bottom as in the mockups. The window title is still set (`Tell · Bench`) for Mission Control and VoiceOver but hidden visually.
- Every control is reachable by Tab, shows a visible focus mark (a 2 pt vermilion underline or outline, never the default blue ring), acts on Space or Return, and has a VoiceOver label, value and hint. Decorative marks are hidden from accessibility.
- Chrome transitions are 160 ms ease-out opacity or offset changes, interruptible, and never run while a stimulus is playing. With Reduce Motion they are plain cross-fades.
- No dead controls. A disabled control says why next to it.

## Screens in this layer

### Chrome
`ContentView` switches on `model.screen`. Header row on every screen: `TELL` (left, bold caps), the screen name, and the context at right (`SLIDE · TELL · 12 ROUNDS`). A banner line (ink ground, paper text, with a Dismiss or Retry action) appears under the header when `model.banner` is set.

### Bench (`bench-light.png`, `bench-dark.png`, `bench-error-light.png`)
- Two spec fields with 120 pt letters A and B. Each field is a real single-line text field (monospaced, no bezel, underline; vermilion underline when focused) backed by `NSTextField` or SwiftUI `TextField` with plain style. Under each: the parse status line (`spring, settles in 0.61 s, overshoots 1.5%`) or the error and its suggestion. Clicking the suggestion replaces the field text.
- Typing is live. Paste of two lines fills both fields (`BenchDraft.paste`). Tab moves A to B to the stimulus choice to the test choice to Begin.
- Shared curve plot: A solid, B dashed, both in ink; time axis in ms to the longer settling time; dotted line at 1.0; the vermilion bracket at the largest gap with `9.7% of the travel at 98 ms` computed from `draft.gap`. If one spec does not parse, draw the other and the note from the mockup. The plot grows with spare window height (min 96 pt, max 260 pt).
- Segmented choices as in the mockup (a heavy rule above the selected word): `Slide / Sheet / Scale` and `Tell / Limit`. Arrow keys move within a group. When Limit is chosen, spec B's field is replaced by a `Duration / Bounce` choice in the same place and style, with one grey line under the tabs, `Spec A only, played twice, one play changed.`; the plot shows A alone. The rule under the spec row sits at the same y in both modes (a `LayoutReport` check compares `bench-*` with `bench-limit-*` at three sizes).
- The sentence at bottom left changes with the mode. Tell: `You will see A, B and an unlabelled X. Say which one X was.` Limit: `You will see two plays, A and B. Both are your spec, one of them altered.` on two lines (the test screen asks which was quicker or bouncier).
- Begin block: vermilion, full height of that row, `RETURN ↵` hint. Disabled state is an outline with the reason from `draft.readiness` beside it (an empty field reads `Paste a spec into A.` or `Paste a spec into B.`). Return anywhere on the Bench begins when ready (including from inside a text field).
- Below-pixel warning from APP_SPEC appears as a line under the plot when `GapAnalysis.isBelowDisplayResolution`.
- An `Examples` menu in the header context area (a plain text button `EXAMPLES ▾` using `Menu` styled borderless) lists `Examples.all`. First launch shows the first example already filled in, with the one-line hint `Paste two animations from your code, or start with this pair.` above the fields until the first edit.

### Tell test (`test-light.png`, `test-dark.png`)
- Stage band, 200 pt tall (grows to 280 pt on tall windows), with registration marks at start and end of travel, the ruler in points under it, `STAGE · SLIDE` at top left and the measured rate (`160 Hz`) at top right. The stage hosts `StageRepresentable`. The object is ink on paper, paper on ink.
- The stage travel is the stage width minus 2 x 152 pt, capped at 800 pt (change the engine's 640 pt cap to 800). The ruler and marks follow the real travel.
- Three letter blocks A, B, X with `PLAY A [A]`, `PLAY B [B]`, `PLAY X [SPACE]` beneath. They are buttons. While a letter is playing its block is inverted (ink block, paper letter; X is a vermilion block with paper letter). X is always vermilion. A small filled square after the label marks letters already played this round.
- `Which was X?` with answer buttons `X is A ←` and `X is B →`. Until X has been played they are outlined in 30% ink with `Play X first.` under them, and pressing an arrow key flashes that line (opacity pulse, no shake).
- Twelve (or 24) round strokes: done rounds ink, the current one vermilion, future ones 25% ink. No stroke shows right or wrong. `ROUND 5 OF 12` under them and `Nothing is marked right or wrong until the end.` at right.
- `model.notice` (late frame) shows as a line directly under the stage, replacing the ruler caption for 3 s.
- After an answer: `sound.tick()`, the answered stroke turns ink, the letters' played marks clear, and nothing else moves. The next round is ready at once.
- Esc or Cmd-Period: a sheet-less inline confirmation replaces the question row: `End this test? Answers so far are discarded.` with `End test` and `Keep going` (Return keeps going, Esc again keeps going, E ends). Use this inline pattern instead of `NSAlert`.
- Cmd-Z steps back one answered round (`model.undoAnswer()`).

### Reveal, the signature moment (`reveal-tell-light.png`, `reveal-tell-dark.png`, `reveal-guess-dark.png`)
Build this with the most care. It is one `RevealView` driven by a `TimelineView(.animation)` clock or a display link, with a single `phase` time so it can be skipped, replayed (`model.revealToken`) and rendered still.

Sequence from `t = 0` when the screen appears:
1. 0 to 0.4 s: the screen is laid out but empty of result: header, and the exposure plate with A and B letters, START and END rules and the time axis. No verdict yet. Stillness.
2. 0.4 s to 0.4 + W, where W is the plate window (longer settling time): both objects travel their rows in real time, driven by `spec.progress(at:)`, each leaving exposures at the 14 fixed time steps from `PlateGeometry`. An exposure is a 40 pt square, radius 4, filled with its row colour (amber A, blue B) at an opacity that ramps from 0.16 for the first to 0.55 for the thirteenth, with a 1 pt outline of the same colour at 0.7; the last is solid. Because exposures are equal steps in time, they bunch where the motion slows. That bunching is the picture, do not even it out.
3. +0.15 s: the exposure pair at the largest gap gets dashed outlines and the vermilion bracket draws between their leading edges (width grows from zero over 180 ms) with the label `77 pt apart at 98 ms`. If the gap is under 1 pt write `Less than a point apart`.
4. +0.25 s: the verdict sets: headline in display Bold sized to fit the content width on one line (largest that fits, max 132 pt), full stop in vermilion. It appears with a 120 ms opacity change only. `sound.verdict()` plays here. The stat table (ROUNDS, CORRECT, P-VALUE, LARGEST GAP, AT) appears with it.
5. +0.2 s: the round strokes appear left to right at 30 ms intervals, tall ink for correct, short vermilion for missed, with the legend `TALL, X IDENTIFIED · SHORT, MISSED`. Then the specs line, each spec after its colour swatch and the letter `A` or `B`, and the actions row.

Any key or click during the sequence jumps to the final state. Cmd-R replays from the start. With Reduce Motion the final state shows at once (no travel), and the sound still plays. When opened from the Logbook, show the final state at once without sound.

Layout order in the final state is the mockup's: verdict, table, plate, specs, rounds, actions. The plate replay happens in place, so nothing shifts when the verdict arrives: reserve the verdict's and table's space from the start.

Actions row: `Copy result ⇧⌘C`, `Save card ⌘S`, `Run again ⇧⌘R`, and a fourth that depends on the verdict: `Make it harder ⌘D` after "You can tell." (disabled with the reason `These are already as close as Tell can make them.` when `Harder.halfway` is nil), `Run 24 rounds` after "Too close to call.", `New test ⌘N` after "You were guessing.". After Copy, the label reads `Copied` for 1.2 s. Save card belongs to the next layer. In this layer leave that button out and lay the row out with three actions. Do not ship a dead button.

One plain sentence explains the p-value for people who do not read statistics. It sits at the right end of the ROUNDS legend row's line above the strokes, or under the table if that reads better, in 13 pt Regular at 70% ink: `Pure guessing does this well 3 times in 1,000.` Add `ResultText.plainChance(_ p: Double) -> String` to TellCore with tests: it picks the denominator 100 when p >= 0.01, 1,000 when p >= 0.001, otherwise 10,000, rounds the numerator to the nearest whole number with a floor of 1 (`fewer than 1 time in 10,000` when p < 0.00005), and uses `time` for 1. Examples: 0.613 gives `Pure guessing does this well 61 times in 100.`, 0.003 gives `... 3 times in 1,000.`, 0.0002 gives `... 2 times in 10,000.`.

## Verification you must do before reporting

- `xcodegen generate`, build scheme `Tell`, run tests on scheme `TellCore`: zero warnings, zero failures. Both need the sandbox disabled; always `-derivedDataPath ./dd`; filter output.
- You cannot launch GUI apps. Instead add an offscreen snapshot mode outside the normal code path: launching with `-TellSnapshot <directory>` renders each screen at 1200x780 in light and dark with `ImageRenderer` (or an offscreen `NSHostingView` and `cacheDisplay`) from fixed sample state (the same samples as the mockups) to PNG files, then exits without showing a window. If running the built binary directly from your shell works for this mode, run it, look at every PNG next to its mockup and fix differences. If it does not run from your shell, say so and I will run it.
- List in your report every place where the result differs from the mockup on purpose.

## Rules

No third-party code, no downloads, no `timeout`, no sudo, no git commands, stay inside the project root, do not edit `design/` or `docs/`. Comments only where the why is not obvious. No TODOs, no placeholder text, no dead controls. Keep files under about 300 lines; one screen per file in `Sources/Tell/UI/`. Reply in under 200 words: build and test result lines, what differs from this spec and why, and the three weakest visual details left.

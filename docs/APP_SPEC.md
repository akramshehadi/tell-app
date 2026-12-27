# Tell app specification (structure and behaviour)

The app target `Tell` draws, plays and stores. All decisions about what is true come from `TellCore` (see `CORE_SPEC.md`). Visual tokens live in `DESIGN_BRIEF.md` and `Sources/Tell/Theme.swift`. This file fixes behaviour.

## Rules for every screen

- Every visible control works. No placeholder, no fake data, no dead button.
- No network. No account. No permission prompt. Data stays on this Mac.
- Chrome never moves while a stimulus plays.
- Every control has a VoiceOver label, is reachable by keyboard, and meets 4.5 to 1 contrast for text.
- Reduce Motion: chrome transitions become cross-fades and the reveal becomes a still plate. The stimulus still moves, because it is the subject of the test, and the Bench says so once.

## Data directory

`AppPaths.dataDirectory` is `~/Library/Application Support/Tell/` unless the launch argument `-TellDataDirectory <path>` is given. It holds `logbook.json` and `settings.json`. Settings are kept in `settings.json`, not in UserDefaults, so a test run pointed at a scratch directory leaves no trace elsewhere. Window frame is saved in `settings.json` too.

## State

```swift
enum Screen { case bench, tell, limit, tellResult(LogEntry), limitResult(LogEntry), logbook }
@MainActor @Observable final class AppModel   // owns screen, bench draft, the running session, logbook, settings
```

`BenchDraft` holds: `mode` (tell or limit), `aText`, `bText`, parsed results for both, `stimulus` (slide, sheet, scale), `limitDimension`, `rounds`.

## Bench

- Two spec fields, A and B, monospaced, each with a live status line under it: the parsed summary (`spring, settles in 0.61 s, overshoots 1.5%`) or the parse error and its suggestion. Parsing runs on every edit.
- A curve preview that draws both progress curves over the shared window, A and B told apart by label and line style as well as colour.
- Stimulus choice: Slide, Sheet, Scale. A small live preview of the chosen stimulus plays A when the pointer rests on field A or the field has focus and the user presses Option-Return. (Preview is allowed here because the Bench is not blind.)
- Test choice: Tell or Limit. In Limit mode field B is replaced by the dimension choice (Duration or Bounce). Bounce is unavailable for curves, with the reason shown.
- Begin button, default action, Return. Disabled with a stated reason when: a spec does not parse; A and B are the same motion (`A and B are the same motion. There is nothing to tell apart.`).
- Warning, not a block, when `GapAnalysis.isBelowDisplayResolution` is true: `On this display the two never differ by a full pixel.`
- Examples menu fills both fields: `50 ms apart`, `Snappy or smooth`, `A little more bounce`, `Standard curve or ease-out`, `Can anyone tell? (10 ms)`.
- First launch: fields hold the `50 ms apart` example and one sentence explains the test: `You will see A, B and an unlabelled X. Say which one X was.`
- Paste into a field accepts any text. A pasted block that holds two specs on two lines fills both fields.

## Stage (shared by Tell and Limit)

- An `NSView` with layer-backed drawing, driven by `NSView.displayLink(target:selector:)`. Each tick: `t = link.targetTimestamp - start`, `p = spec.progress(at: t)`, set the layer transform inside `CATransaction` with actions disabled, record the timestamp in a `FrameLog`.
- A play runs for `settlingDuration` plus a 250 ms hold. Then the object fades out in 120 ms, returns to the start and fades in, so the reset is never seen as motion.
- Interruptible: any play key during a play cancels it and starts the new one from rest. A cancelled play does not count as played.
- If the `FrameLog` of a finished play is not clean, the play is voided: it does not count, and a quiet line says `A frame arrived late. That play does not count.` This can be switched off in Settings.
- Stimuli. Slide: a rounded square travels horizontally, travel = stage width minus margins, capped at 640 pt. Sheet: a panel rises from the bottom edge by its own height. Scale: a rounded rectangle grows from 0.6 to 1.0 about the centre.
- The corner of the stage shows the measured refresh rate (`160 Hz`), updated on `NSWindow.didChangeScreenNotification`.

## Tell test

- Keys: `A` plays A, `B` plays B, Space plays X, Left Arrow answers "X is A", Right Arrow answers "X is B". The same five actions exist as on-screen controls.
- Answers are refused until X has finished playing once. The answer controls show why.
- No feedback after an answer beyond a tick and the progress mark filling. Progress marks never show right or wrong.
- Command-Z steps back one round. Escape or Command-Period asks `End this test? Answers so far are discarded.` and returns to the Bench.
- After the last answer the session is stored in the logbook and the reveal begins.

## Reveal (the signature moment)

1. 400 ms of stillness.
2. The plate: A on the upper track and B on the lower replay together at true speed. As each passes a fixed time step (window divided into 13 intervals, 14 exposures) it leaves an exposure. Earlier exposures are fainter.
3. A bracket draws at the time of the largest gap with its label, for example `75 pt apart at 100 ms`.
4. The verdict fades up: `You can tell.`, `Too close to call.` or `You were guessing.` Under it the count and exact p: `11 of 12 · p = 0.003`. One low tone.
5. The round marks now show which rounds were right.

Any key or click skips to the finished state. Command-R replays it. The plate always draws progress as horizontal travel, whatever the stimulus was.

Actions: Copy Result (Shift-Command-C), Save Card (Command-S, PNG through a save panel), Run Again (Shift-Command-R, same specs, fresh session), Make It Harder (Command-D, loads the Bench with B moved halfway toward A when both are the same kind; hidden otherwise), and for `Too close to call.` a `Run 24 rounds` action. New Test (Command-N) returns to the Bench.

## Limit test

- Each round has two intervals, named A and B, one holding the reference and one the variant. Keys as in Tell: `A`, `B` play; Left and Right answer `A was quicker` or `B was quicker` (or `bouncier`). Both must finish once before an answer is accepted.
- Progress shows `Round 9 · 1 of 8 turns`. No right or wrong.
- Result: `You can feel a 9% change in duration.` with the second line `At 350 ms that is 31 ms.`, and the staircase drawn as a track of delta by round with reversals marked. If the floor was reached: `You reached the floor of this test, 0.5%.` If the ceiling: `Not felt at 100%.` with `Even double the duration went unnoticed. Try a longer animation.`, or, when the right count is improbably low for guessing (lower-tail binomial p of 0.05 or less), `Wrong N of M.` with `Guessing is rarely this wrong. You may have picked the other play each time. Run it again and choose the quicker play.`

## Logbook

- Newest first. Each row: date, verdict or threshold, the specs, count and p. Selecting a row shows its plate or staircase again, with Replay, Copy Result, Save Card and Run Again.
- Delete with the Delete key, undoable through the window's `UndoManager`.
- Empty state: `No tests yet. Finished tests are kept here, on this Mac.`
- A corrupt file is set aside and the app says so once: `The logbook could not be read. It was kept as logbook.corrupt-….json and a new one was started.`

## Settings (Command-Comma)

Rounds per Tell test (12 or 24). Sounds (on or off). Discard plays with a late frame (on or off). A line stating where data is stored, with a Show in Finder button.

## Menus

- Tell: About Tell, Settings…, Hide, Quit.
- File: New Test (Cmd-N), Examples submenu, Save Card… (Cmd-S), Close (Cmd-W).
- Edit: Undo, Redo, Cut, Copy, Paste, Select All, Copy Result (Shift-Cmd-C).
- View: Bench (Cmd-1), Logbook (Cmd-2), Enter Full Screen.
- Test: Begin (Cmd-Return), Play A, Play B, Play X, Answer A, Answer B, End Test (Cmd-Period), Replay Reveal (Cmd-R), Run Again (Shift-Cmd-R), Make It Harder (Cmd-D).
- Window: standard.
- Help: Tell Help (opens a help window: how the test works, what p means, what the app cannot know).

Menu items are disabled when they do not apply. Single-letter keys are handled by the stage view when it has focus, never while a text field is being edited.

## Window

Default 1200 by 780, minimum 860 by 640, resizable, full screen. The stage scales with the window. One main window. Closing it quits the app (`applicationShouldTerminateAfterLastWindowClosed` true).

## Sound

Generated in code with `AVAudioEngine`: a short neutral tick per answer and one low tone for the verdict. Stimuli are silent. No audio session permission is needed for output.

## Error and edge states

- Spec does not parse: inline message and suggestion, Begin disabled.
- Display link unavailable or refresh rate unknown: the stage says `Refresh rate unknown` and late-frame checks are off for that play.
- Window moved between displays during a play: the play is voided.
- Logbook cannot be written: a banner `Could not save this result.` with a Try Again action. The result stays on screen.
- Save Card cancelled or failed: nothing happens, or an alert with the system's reason.

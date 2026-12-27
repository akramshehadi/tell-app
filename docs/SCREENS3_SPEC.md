# Tell app, layer 3: Limit, Logbook, Settings, Help, Save Card, menus, accessibility

Layer 2 (`docs/SCREENS_SPEC.md`) built Theme, Kit, the chrome, the Bench, the Tell test and the Reveal in `Sources/Tell/UI/`. This layer finishes the app. The rules for every screen in `docs/SCREENS_SPEC.md` apply here unchanged. Behaviour comes from `docs/APP_SPEC.md`. Looks come from `design/final/out/`: `limit-test-dark.png`, `limit-result-light.png`, `logbook-light.png`, `logbook-empty-dark.png`. Reuse the layer 2 components (header, ruled table, action row, round strokes, letter blocks, stage band). Do not fork them: extend them where a screen needs a variant.

Where this file and the mockups disagree, this file wins.

## Limit test (`limit-test-dark.png`)

- Same stage band as the Tell test. Two letter blocks, A and B, with `PLAY A [A]` and `PLAY B [B]`. No X. No vermilion letter: here vermilion marks only the current round stroke.
- Question `Which was quicker?` (or `Which was bouncier?` for the bounce dimension). Answer buttons `A ←` with `A was quicker` under it and `B →` with `B was quicker`. Until both have been played once they are outlined at 30% ink with `Play both first.`.
- Progress: one stroke per answered round, growing to the right, the current one vermilion. Reversal rounds get a small dot above their stroke only after the test has ended (on the result), never during it. Label: `ROUND 9 · 1 OF 8 TURNS`; while the end-test question is up the footer reads `ROUND 9 · 1 OF 8 TURNS · E ENDS THE TEST · ESC KEEPS GOING`, and `Keep going` (with an `Esc` key name set like the `E` of `End test`) is the stronger ink tile. Right side: `Nothing is marked right or wrong.`
- The inline end-test confirmation, Cmd-Z step back if the model supports it (hide the menu item if not), late-frame notice and sounds behave as in the Tell test.

## Limit result (`limit-result-light.png`)

- Headline in the same display style as the verdict, sized to fit one line, full stop in vermilion: `You can feel 9%.` Under it in 15 pt: `A 9% change in duration. At 350 ms that is 31 ms.` For bounce: `A 12% change in bounce.` and the second sentence only if TellCore gives a meaningful absolute figure.
- Floor reached: headline `Below 0.5%.` and the line `You reached the floor of this test. You were still telling them apart at 0.5%.` Ceiling: headline `Not felt at 100%.` and the line `Even double the duration went unnoticed. Try a longer animation.`; when the number of right answers is at or below the 5% lower tail of guessing, headline `Wrong N of M.` and the line `Guessing is rarely this wrong. You may have picked the other play each time. Run it again and choose the quicker play.` (`bouncier` for bounce). The Logbook row and the card take the same headline. Take numbers from `LimitResult`, never from literals.
- Ruled table: ROUNDS, TURNS, IN MILLISECONDS (`>473 ms` at the ceiling, `<2 ms` at the floor; for bounce the third cell is `Damping`, or `Threshold` at a bound) and SMALLEST TRIED. The staircase keeps 8 pt clear of the plot's top and bottom, and a gridline a step lies exactly on is not stroked.
- Staircase plot: delta by round on a log scale, a step line in ink, a dot on each reversal, the vermilion threshold line across with its value at the right end. It appears with the same restraint as the reveal: the step line draws left to right over 600 ms, then the threshold line sets and `sound.verdict()` plays. Any key skips. Reduce Motion shows it at once.
- Actions: `Copy result ⇧⌘C`, `Save card ⌘S`, `Run again ⇧⌘R`, `New test ⌘N`.

## Logbook (`logbook-light.png`, `logbook-empty-dark.png`)

- Ruled table, newest first: DATE, RESULT (`You can tell.` or `9% duration`), SPEC A, SPEC B (for Limit: the dimension), COUNT (`11 of 12` or `20 rounds`), P. Specs in SF Mono, truncated in the middle. Dates as `26 Dec 2026, 14:05`, relative words only for today and yesterday.
- One row is selected (inverted: ink row, paper text). Up and Down move the selection, Return or a double click opens the entry as its result screen (final state at once, no sound) with the header context `ENTRY · 26 DEC 2026, 03:20` (the date in `LogText`'s form; at the narrowest window the section reads just `ENTRY` rather than touch the nav slot) and Esc returning to the Logbook with the same row selected. The list scrolls with the header row fixed. It must stay smooth with 2,000 entries (use `List` or a lazy stack, not a plain `VStack`).
- Actions row acts on the selected row: `Open ↵`, `Copy result ⇧⌘C`, `Save card ⌘S`, `Run again ⇧⌘R`, `Delete ⌫`. Delete is undoable (Cmd-Z, Shift-Cmd-Z) through the window's undo manager and the selection moves to the next row.
- Empty state: `No tests yet` in display Bold with a vermilion full stop, the grey line `Finished tests are kept here, on this Mac.` and one action `New test ⌘N`.
- Corrupt-file and newer-version banners from APP_SPEC use the chrome banner.

## Save Card

`model.saveCard()` renders a dedicated `CardView` to PNG with `ImageRenderer` at 2x and writes it through `NSSavePanel` (PNG only, suggested name `Tell, You can tell, 2026-12-26.png`). The card is always paper (light) whatever the app appearance, 1200 x 750 pt: `TELL` and the date at the top, the headline, the table, the plate (or staircase) in its final state, both specs in full in SF Mono, and a last small line `Blind test, 12 rounds, 160 Hz display.` No app chrome and no buttons on it. Cancel does nothing. A write failure shows an alert with the system's reason. Add the `Save card ⌘S` action that layer 2 left out of the Reveal.

## Settings (Cmd-Comma)

A SwiftUI `Settings` scene in the Exam style, fixed width 480 pt, paper ground, ruled rows: `ROUNDS PER TEST` with the word choice `12 / 24`, `SOUNDS` `On / Off`, `DISCARD PLAYS WITH A LATE FRAME` `On / Off` with the grey line `A late frame changes the motion you saw. A discarded play is shown again.`, and `DATA` with the folder path in SF Mono, the line `Nothing leaves this Mac.` and a `Show in Finder` action (`NSWorkspace.activateFileViewerSelecting`). Changes apply at once and persist.

## Help (Help menu, `Tell Help`, Cmd-?)

A separate resizable window, 620 pt wide, scrolling, Exam typography, no images. Sections, each short and plain:
1. `How the test works` (A, B, the unlabelled X, 12 rounds, nothing marked until the end).
2. `What the verdict means` (the three verdicts and their p thresholds, and the plain-chance sentence).
3. `Reading the plate` (equal steps in time, bunching, the bracket).
4. `Limit` (what the staircase does and what the number means).
5. `What Tell cannot know` (it tests you on this display today; frame times are the display's targets, not photons; one test is one test and Tell never pools them; a motion you cannot tell apart here may still differ on another display).
6. `Keys` (a ruled two-column table of every shortcut).
7. `Spec formats` (the SwiftUI and CSS forms accepted, with one example each, taken from what `SpecParser` really accepts).

## About

The standard About panel with the app icon, version, and the credits line `A blind test for motion.`

## Menus

Exactly the menus in APP_SPEC, built with SwiftUI `.commands` (replace or remove the default items that do not apply, such as New Window and the tab items). Every item calls a model intent and is disabled through the model's `canX` flags when it does not apply. Shortcuts shown in menus must match the hints on screen. Plain-letter and arrow shortcuts are shown in the Test menu but handled by the existing key monitor (do not double-fire).

## Accessibility pass over the whole app

- VoiceOver: every screen has a sensible reading order. The stage is one element labelled `Stage` with the value `Idle`, `Playing A` and so on. Plays and answers post announcements (`Played A`, `Round 5 of 12`). The plate and the staircase are each one element with a full-sentence description of what they show. Round strokes read as one summary, not 12 elements.
- Keyboard: full Tab order on every screen, visible focus mark, Space and Return activate. Nothing needs the mouse.
- Reduce Motion: chrome and reveal sequences do not animate. The stimulus still plays, because it is the thing under test: say so once in Help.
- Increase Contrast: grey text and 25% strokes go to at least 60% ink. Differentiate Without Colour is already met (rows, labels, solid and dashed): check nothing relies on amber against blue alone.
- Text contrast: all text at least 4.5 to 1 against its ground in both appearances. Compute it for every Theme text colour and fix any that fail.

## Verification before reporting

- Build scheme `Tell` and test scheme `TellCore` with zero warnings and zero failures.
- Extend `-TellSnapshot` to cover every new screen and state (limit test, limit result normal, floor and ceiling, logbook with rows, logbook empty, settings, help, the card) in light and dark, run it, compare with the mockups and fix differences.
- `-TellSelfTest` must still pass. Extend it with a short Limit run through the model's intents (answer at random until finished or 30 rounds) and report the final screen.

## Rules

As in `docs/SCREENS_SPEC.md`. No third-party code, no downloads, no `timeout`, no sudo, no git, stay inside the project root, do not edit `design/` or `docs/`. No TODOs, no placeholder text, no dead controls. Reply in under 200 words: result lines, deliberate differences, and the three weakest details left.

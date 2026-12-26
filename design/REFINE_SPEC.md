# Refinement round: the Exam direction, all key states

Read `DESIGN_BRIEF.md`, `docs/APP_SPEC.md` and decision D11 at the end of `DECISIONS.md` first. The base is `design/exam/` (Kit.swift, Bench.swift, Test.swift, Reveal.swift, mock.swift, build.sh). Copy it to `design/final/` and work there. Do not edit `design/exam/`.

Same technique as before: SwiftUI views rendered to PNG by a swiftc-built CLI, 1200 x 780 pt window at 2x (2400 x 1560 px) with a title bar and traffic lights, fonts that ship with macOS only, real spring maths. Build with `swiftc -O -module-cache-path "$TMPDIR/mc" -o bin/mock *.swift`. `sips` needs the sandbox disabled.

## Tokens (put them in one `Theme` type so the app can reuse it)

- Paper #FBFAF7, ink #111111. Dark: ground #111111, type #F2F0EA.
- Vermilion #E03A1E (lighten slightly in dark only if contrast needs it). Vermilion means the unknown or the finding: X, the full stop of the verdict, the gap bracket, a focused field. Nothing else is vermilion. Begin stays a vermilion block.
- A amber and B blue appear only on result screens. Pick values that pass 3 to 1 against both grounds. Always doubled by a letter label and by position.
- Secondary text 60% ink, tertiary 38%, hairlines 14%, rules 100% at 1 pt.
- Display: Helvetica Neue Bold, tight tracking. Text: Helvetica Neue Medium and Regular. Specs, numbers in captions, key hints: SF Mono. Tabular figures everywhere a number can change.
- 12-column grid, 48 pt outer margins, 24 pt gutters, 8 pt baseline unit. Flat. No shadows, no gradients, no rounded cards. Corner radius 0 except the stimulus object (4 pt) and keycap hints (3 pt).

## Changes to the three existing screens

Bench
- Shrink the A and B letterforms to about 120 pt so the spec fields get room. Fields must look editable: mono text on a 1 pt underline, the focused field has a vermilion underline and a caret.
- Replace the two small curve previews with one shared plot across the full width between the spec block and the choices: A solid, B dashed, both ink, a vermilion bracket where they are furthest apart with its label (`9.4% of the travel at 100 ms`). This fills the airy lower third.
- Keep the choices (Slide, Sheet, Scale; Tell, Limit), the sentence, and Begin with its Return hint.

Test
- Stage band about 200 pt tall with registration marks, a ruler under it (minor tick every 10 pt, major every 100 pt, labelled in pt), and the refresh rate (`160 Hz`) small in the top right corner of the band.
- Letter states: idle ink; the one playing is drawn inverted (ink block, paper letter) for A and B; X is always vermilion and when playing is a vermilion block with a paper X.
- Answer buttons have a disabled state (38% outline, caption `Play X first`) and an enabled state.
- Progress: 12 strokes. Answered strokes are heavy, the current one is vermilion, the rest hairline. Never right or wrong here.

Reveal
- Exposures are the stimulus object itself (a 40 pt square, 4 pt radius), 14 per motion at equal time steps, outline only with opacity rising from 25% to 100%, the last one solid. The two exposures at the largest gap are dashed, joined by the vermilion bracket and its label. Make the plate taller so it is the centre of the screen. Keep START and END marks and add a small time scale.
- The count must appear once. Keep the ruled table (ROUNDS, CORRECT, P-VALUE, LARGEST GAP, AT) and remove the line under the headline.
- Add the 12 round strokes, now showing the outcome: right is a heavy stroke, wrong is a short vermilion stroke.
- Actions as a ruled row: Copy result, Save card, Run again, Make it harder, each with its shortcut.

## New screens

1. Reveal, `You were guessing.` A `.spring(response: 0.30, dampingFraction: 0.8)`, B `.spring(response: 0.31, dampingFraction: 0.8)`, 6 of 12, p = 0.613, with the true largest gap computed from the maths. The plate should make it obvious the two nearly coincide.
2. Limit test in progress: same layout as Test without X. Letters A and B, the question `Which was quicker?`, answers `A` and `B`, progress as `Round 9` and `Reversal 3 of 8`.
3. Limit result: headline `You can feel 9%.` Second line `A 9% change in duration. At 350 ms that is 31 ms.` A staircase plot: delta (log scale, in %) by round as a stepped line, reversals marked, the threshold as a vermilion rule. Table: ROUNDS, REVERSALS, THRESHOLD, IN MILLISECONDS.
4. Logbook: full-width ruled table, newest first, about 7 rows of believable varied entries (date, verdict in bold, spec A, spec B, count, p), one row selected as an inverted bar, a header row in small caps.
5. Logbook empty: the sentence `No tests yet. Finished tests are kept here, on this Mac.` set large, nothing else but the header rules.
6. Bench with an error: field B holds `cubic-bezier(0.4, 0, 0.2)`, its status line reads `cubic-bezier needs four numbers.` with the suggestion `Try cubic-bezier(0.4, 0, 0.2, 1) 300ms`, Begin is disabled (outline, 38%) with the reason beside it.

## Output

Each screen as `out/<name>-light.png` or `-dark.png`. Bench, Test and the `You can tell.` reveal in both light and dark. The others in one mode each, your choice, mixed. Then three contact sheets, each 2 x 2 at 2400 x 1560 px total:
- `out/sheet-a.png`: bench light, bench dark, test light (X playing, answers disabled), test dark (answers enabled).
- `out/sheet-b.png`: reveal `You can tell.` light, reveal `You were guessing.` dark, limit result light, limit test dark.
- `out/sheet-c.png`: logbook light, logbook empty dark, bench error light, reveal `You can tell.` dark.

Look at every sheet yourself and fix alignment, clipping, overlap and weak contrast before reporting. Reply in under 150 words with the three weakest remaining details.

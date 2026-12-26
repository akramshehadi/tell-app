# Mockup task, shared by all three directions

Read `DESIGN_BRIEF.md` first. It describes the app, Tell. Your prompt names ONE visual direction. Render that direction only.

## What to produce

A Swift command-line program that draws four static mockup screens with SwiftUI and writes PNG files. No app is needed, only pictures. They must look like finished product design, not wireframes.

- Folder: `design/<direction>/` (your prompt gives the folder name). Touch nothing outside it.
- Source in `mock.swift` (split into more files if you like), a `build.sh` that compiles with `swiftc -O -module-cache-path "$TMPDIR/mc" -o bin/mock *.swift`, and output in `out/`.
- Each screen is a 1200 x 780 pt window drawn at 2x (2400 x 1560 px), including a simple title bar with the three traffic lights so it reads as a Mac window.
- Render with `ImageRenderer` (scale 2) or an offscreen `NSHostingView`. Running the binary may need the sandbox disabled. That is allowed for running your own binary only.
- Files: `out/1-bench-dark.png`, `out/2-test-dark.png`, `out/3-reveal-dark.png`, `out/4-reveal-light.png`, and `out/sheet.png`, a 2 x 2 contact sheet of the four at 2400 x 1560 px total.
- Fonts: only fonts that ship with macOS. No downloads, no packages, no network.

## Screen content (identical across directions, so they can be compared)

1. **Bench** (set-up). Two spec fields. A is `.spring(response: 0.35, dampingFraction: 0.8)`. B is `.spring(response: 0.30, dampingFraction: 0.8)`. Each field shows that it parsed (for example "spring, settles in 0.61 s") and a small curve preview. A choice of what moves: Slide, Sheet, Scale (Slide chosen). A choice of test: Tell (12 rounds, chosen) or Limit. One primary action, Begin, with the Return key hint. A short line that says what will happen: "You will see A, B and an unlabelled X. Say which one X was."
2. **Test**, round 5 of 12, X has just played. The stage with the moving object at rest at its end position. Three play controls with their keys: A (key A), B (key B), X (Space). Two answer controls: "X is A" (left arrow) and "X is B" (right arrow). Progress as 12 marks with 4 done. No mark may show whether an answer was right. Nothing else.
3. **Reveal**, dark. Verdict "You can tell." Count and p-value "11 of 12 · p = 0.003". The plate: both motions as multiple exposures along the track, A in amber and B in blue, about 14 exposures each sampled at equal time steps, so spacing shows speed. A bracket or marker at the largest gap with the label "75 pt apart at 100 ms". Both specs as code. Three quiet actions: Copy result, Save card, Run again.
4. **Reveal**, light appearance. Same content.

Use real spring maths for the exposures: progress(t) = 1 - e^(-z w t) (cos(wd t) + (z w / wd) sin(wd t)), w = 2 pi / response, z = dampingFraction, wd = w sqrt(1 - z^2). Sample t from 0 to 0.52 s in 14 equal steps.

## Quality bar

Apple Design Award level. Real typographic hierarchy, exact alignment to a grid, considered spacing. Forbidden: purple or blue gradients, glowing orbs, glass cards, sparkle icons, rows of identical rounded cards, emoji. During the test screens the stage shows no colour that tells A from B.

## When done

Open each PNG yourself and look at it critically. Fix clipped text, overlaps, misalignment and anything that looks like a default. Then reply in under 150 words: what you built, the file paths, and the two weakest things about the result.

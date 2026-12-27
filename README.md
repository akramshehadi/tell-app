# Tell

**Tell is a blind test for motion. Paste two animations, watch A, B and a hidden X, and find out whether you can really tell them apart.**

Designers and engineers argue about springs. Is `response: 0.30` different from `response: 0.35`? Does anyone feel 50 ms? Tell settles it the way audio people settle arguments about cables. It plays both animations on a stage, hides one of them behind an X, and counts how often you name it. After 12 rounds it gives an exact verdict and shows where the two motions were furthest apart.

It runs the animations with Apple's own `Spring` and `UnitCurve` types, on your display, at its real refresh rate. That is why it is a Mac app and not a web page.

![The Bench, where two specs are pasted and compared](screenshots/01-bench.png)

![A round of the blind test: A, B and the hidden X](screenshots/02-test.png)

![The result of a blind test, with both motions drawn as exposures](screenshots/03-result.png)

![A capture of the real window in dark mode, showing a result](screenshots/window/05-result-can-tell.png)

The first three images are drawn by the app's snapshot mode. The fourth is a capture of the real window. More of both kinds are in [`screenshots/`](screenshots/), and [`screenshots/README.md`](screenshots/README.md) says how each was made.

## How to use it

1. **Paste two specs.** Field A and field B take a SwiftUI animation (`.spring(response: 0.35, dampingFraction: 0.8)`, `.snappy`, `.easeInOut(duration: 0.3)`) or a CSS timing (`cubic-bezier(0.4, 0, 0.2, 1) 300ms`, `ease-out 0.2s`). The chart under the fields draws both and marks where they differ most. The Examples menu has five pairs if you have none at hand. The app opens on the first of them.
2. **Choose what moves.** Slide, Sheet or Scale.
3. **Press Begin** (Return). Each round, play A, B and X as often as you like (`A`, `B`, `X` or Space), then say which one X was (Left or Right arrow). Nothing is marked right or wrong until the end.
4. **Read the verdict.** "You can tell.", "Too close to call." or "You were guessing.", with the exact chance that guessing would have done as well. Under it, the two motions are drawn as exposures, one picture of the object per time step, with a bracket at their largest gap.
5. **Keep it.** Copy the result as text (⇧⌘C), save it as a card (⌘S), or find it later in the Logbook (⌘2).

The second test is **Limit**. It uses spec A only. Tell plays A against copies of itself that are a little quicker or a little bouncier, and makes the change smaller each time you get two right in a row. It ends with the smallest change you can feel, as a percentage.

Help (in the Help menu) lists every key and the accepted syntax.

## How to build

Requirements: macOS 14 or later and Xcode 26. There are no other dependencies.

```bash
xcodebuild -project Tell.xcodeproj -scheme Tell -configuration Release -derivedDataPath ./dd build
```

```bash
open dd/Build/Products/Release/Tell.app
```

The delivered folder also holds a ready build at `build/Tell.app`. It is signed ad hoc, for this Mac. On another Mac, build it there.

Run the tests for the core logic:

```bash
xcodebuild -project Tell.xcodeproj -scheme TellCore -derivedDataPath ./dd test
```

The Xcode project is checked in, so nothing else is needed to build. It is generated from `project.yml` with [xcodegen](https://github.com/yonaskolb/XcodeGen). After adding or removing a source file, run `xcodegen generate` and commit the result. Warnings are treated as errors.

The smallest window is 860 by 640 points.

Tell keeps two files, `settings.json` and `logbook.json`, in `~/Library/Application Support/Tell/`. It asks for no permissions, has no account and makes no network connection.

## What is in this folder

| Path | What it is |
|------|------------|
| `Sources/TellCore/` | The logic: spec parsers, spring and curve evaluation, the blind test, the staircase, statistics, result text. No UI. |
| `Sources/Tell/` | The app: stage, model, screens, menus, sounds, icon. |
| `Tests/TellCoreTests/` | Unit tests for the core. |
| `DESIGN_BRIEF.md` | The design brief. |
| `UNIQUENESS.md` | The search for existing apps and why this one is new. |
| `DECISIONS.md` | Every choice made without a human, with reasons. |
| `ISSUES.md` | Every issue found in testing and what became of it. |
| `NEEDS_HUMAN.md` | What could not be checked without a person. |
| `design/`, `research/`, `docs/`, `proto/` | Design explorations, research notes, specs and prototypes from the earlier phases. |
| `screenshots/` | The icon and screenshots of the app. `screenshots/README.md` says how each image was made. |
| `Tell.xcodeproj`, `project.yml` | The Xcode project and the file it is generated from. |
| `build/Tell.app` | A Release build, made from a fresh clone of this repository. It is in the delivered folder only. Git ignores `build/`, so a clone has to build its own. |

## Honest strengths

- **The idea fits in one sentence and the app does exactly that.** Nothing else on the Mac lets you take a blind test on two animation specs. `UNIQUENESS.md` has the search.
- **The numbers are real.** The verdict is an exact binomial test, not a score. The copy says what the test can and cannot show.
- **The stimulus is honest.** Plays are timed against the display's own frame clock. A play with a late frame is thrown away and repeated. Five surveys of 200 plays each were run on a 160 Hz display. Three had no late frame in about 18,400. Two, run with the screen locked and other apps busy, had 2 late frames each.
- **It takes the syntax you already have.** You paste from your code. You do not move sliders.
- **It behaves like a Mac app.** Full menus, a key for everything, light and dark, Reduce Motion, increased contrast, accessibility labels, state kept across launches.

## Honest weaknesses

- **No person has taken the test.** The app was built and tested without a human at the machine. Frame logs and screenshots say the engine is right. Nobody has yet said that the verdicts feel fair. This is the first item in `NEEDS_HUMAN.md`.
- **Three kinds of motion only.** Slide, Sheet and Scale. No opacity, colour, rotation or path.
- **Two syntaxes only.** SwiftUI animations and CSS timing functions. No UIKit, Core Animation, Framer Motion or Lottie. SwiftUI modifiers such as `.delay` and `.speed` are named and ignored.
- **It tests one person on one display on one day.** A result does not carry over to another display, and Tell never pools tests.
- **Twelve rounds is a small sample.** The "Too close to call" verdict exists because of it. Twenty-four rounds, in Settings, is firmer and slower.
- **The vocabulary asks a little of you.** Words such as exposures, turns and threshold are explained in Help, not always on the screen.
- **Limit is harder to grasp than the blind test.** A first-time reader of the screens understood the blind test in ten seconds and did not understand Limit without Help. Limit calls its two plays A and B although both come from spec A.
- **Remarkable at the centre, plainer at the edges.** Two rounds of outside review agreed that the blind test, the reveal and the exposures plate are the reason to keep the app. Help, the Logbook and the smallest window are competent and not more. `DECISIONS.md` has the verdicts.
- **Two crashes in testing were never explained.** One automated run in about thirty aborted inside CoreText while measuring a caption (issue 129). Twenty million repeats of the same measurement and two more runs on the same data did not reproduce it. Earlier, six crash reports from one minute pointed at a Logbook row (issue 115) and did not come back after that code was rewritten. No crash was seen in ordinary use. `ISSUES.md` has both.
- **It was tested on one Mac.** An M2 Max on macOS 26 with a 160 Hz external display. The deployment target is macOS 14, and no older system was tried.

## Needs a human

These could not be checked on an unattended run. None of them blocks using the app. The full text is in `NEEDS_HUMAN.md`.

1. **Whether the motions feel different to a person.** Run one test with the example "50 ms apart" and one with "Can anyone tell? (10 ms)" and see that the verdicts feel fair.
2. **ProMotion.** All live runs were on an external display fixed at 160 Hz. Check the stage on the built-in display.
3. **Sound.** The tick and the verdict tone are generated in code. Nobody has heard them.
4. **VoiceOver by ear.** Labels, values and order were checked through the accessibility tree, not by listening.
5. **Pressing Save in the Save Card panel.** The panel and the PNG writer were each seen to work. The automation could not press Save in the panel.
6. **The full screen key.** View > Enter Full Screen works. Its system shortcut, Globe-F, could not be pressed by the tools.
7. **Four checks by hand.** The screen locked partway through testing, so the last fixes were checked by snapshots and an in-process self-test. Still to do by hand: read the fourth Test menu item after a "Too close to call" result, type in a spec field at the smallest window, click the header links with the mouse, and use the menus right after ending a test.

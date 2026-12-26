# PROGRESS

Read this first after any restart. Continue from "Next", do not start over.

## Preflight (2026-12-25)

| Check | Result | Workaround |
|---|---|---|
| Xcode | Xcode 26.2 (17C52), Swift 6.2.3, macOS SDK 26.2, xcodegen installed | none needed |
| Hardware / OS | Apple M2 Max, 32 GB, macOS 26.7.2, one LG ultrawide 3440x1440 display | no built-in trackpad or display assumed; haptics cannot be felt in testing |
| Disk | 600 GB free | none needed |
| Web search | WebSearch tool works | curl to arbitrary hosts is blocked by the command sandbox; use WebSearch and the web-fetch agent |
| Build | `xcodegen` and `xcodebuild` fail inside the command sandbox (cannot write the system temp dir or module cache) | run both with the sandbox disabled, `-derivedDataPath ./build` inside the project |
| Launching an app | Running a GUI binary inside the sandbox cannot reach the window server | launch through the Terminal panel tool (`run_in_terminal`) or computer-use `open_application` |
| Screenshot | `screencapture` fails inside the sandbox | works with the sandbox disabled, including `screencapture -l <windowID>`; computer-use `app_screenshot` also works |
| UI control | computer-use `request_access` granted without a prompt; `app_click` and `app_key` verified on a probe app (2 clicks, 1 key registered) | none needed |
| On-device LLM | `SystemLanguageModel.default.availability` = unavailable, Apple Intelligence is not enabled on this Mac | do not depend on FoundationModels for the core; use Vision, NaturalLanguage, SoundAnalysis, Core ML, Accelerate or Metal. Not changing system settings |
| Other tools | git 2.50, ffmpeg, sips, iconutil, python3 present | none needed |

## Status

- Phase 1 (idea, uniqueness) done. Phase 2 (design) done: Exam direction (D11), icon stop-run-2 (D12), refined screens in `design/final/`.
- Phase 3 (build) in progress.
  - TellCore done (142 tests pass, run by me).
  - Engine layer done and committed as c78a453: model, stage, sounds, icon installed. `-TellSelfTest` run by me on the 160 Hz display: 4 rounds finished, 12 counted plays, 0 late frames in counted plays, logbook written.
  - Layer 2 screens done (Theme, Kit, chrome, Bench, Tell test, Reveal, plain Limit result, Logbook, Settings). Verified by me on 2026-12-26: build clean, 146 TellCore tests pass, `-TellSnapshot` writes 29 PNGs, `-TellSelfTest` finishes 4 rounds. In the real app I typed two springs, ran all 12 rounds, watched the reveal build, read the result (7 of 12, p = 0.387, "You were guessing."), copied the result text and saw the real icon in the Dock.
  - Layer 3 done (Limit test and result, Logbook, Save Card, Settings, Help, About, menus, accessibility pass, issues 3, 4, 5, 7). Verified by me on 2026-12-26: build clean with no warnings, 172 TellCore tests pass, `-TellSnapshot` writes 49 PNGs. In the real app I saw: empty Bench with calm prompts, Examples menu loading a pair, Limit layout, a Limit test starting from Test > Begin, End Test confirmation, Logbook list, open entry with reveal, Delete and Undo Delete Entry, Save Card panel (name and folder right, Save not pressed, see NEEDS_HUMAN 5), Help and Settings windows, About panel, the last pair restored after quit and relaunch.
- Phase 4 (test, fix, polish) in progress.
  - Round 1 testing done by me on 2026-12-26 with real mouse and key input: typed two specs, began with Return, played with keys and clicks, answered with arrows and clicks, ended a test with ⌘. and confirmed, ⌘1 and ⌘2, full screen from the View menu, quit and relaunch restore, light mode (`-NSRequiresAquaSystemAppearance YES`), a whole Limit session by hand (23 rounds, 8 reversals, "You can feel 83%."), Copy result (clipboard read back), window dragged to its minimum size. Idle at the result screen: 0.0% CPU, 104 MB.
  - Round 1 findings: Format menu is back (issue 8), focus marks read as state, a cut-short play stalls the test with almost no hint, "a 83% change", the largest gap changes with window width, plus the two reviews (first-time user, designer). All sent to one implementer as items 1 to 18. Its work is not yet verified.
  - To do after it reports: verify build, tests, snapshots and the real app myself, close issues in `ISSUES.md`, commit, then round 2.

## How to build and test

- `xcodegen generate && xcodebuild -project Tell.xcodeproj -scheme Tell -configuration Debug -derivedDataPath ./dd build`
- `xcodebuild -project Tell.xcodeproj -scheme TellCore -derivedDataPath ./dd test`
- These, git, `sips` and `screencapture` need the sandbox disabled. Launch the app from the terminal tool with `open`, always with `--args -TellDataDirectory <project>/scratch/data` so no file is written outside the project.

## Next

1. Phase 4 round 1: real mouse and keyboard input (full-screen control tools), finish a Limit session by hand, light mode in the real app, resize and full screen, measure late-frame rate over a large sample (issue 1), idle CPU and memory, fix issues 11, 12, 13, two fresh-eyes reviews. Log everything in `ISSUES.md`.
2. Rounds 2 to 5, each a full pass, until one round finds no functional bug and no embarrassing visual flaw.
3. Deliver: clean-checkout build, README, NEEDS_HUMAN.md, final screenshots of the real app.

## Known issues

- Nobody is at the machine, so no human has judged whether the motions feel different. This goes in `NEEDS_HUMAN.md`.
- No trackpad, haptics or ProMotion test is possible from here. The external display runs at a fixed 160 Hz.
- The Limit result headline differs between `design/REFINE_SPEC.md` ("You can feel 9%.") and `docs/APP_SPEC.md`. Use the short headline with the long sentence under it.
- A play can still drop one frame now and then on the 160 Hz display (2 of 14 in one self-test). It is discarded and replayed. Measure the rate in Phase 4 round 1 (issue 1).
- The Dock caches a generic icon for the `dd/` build path. Judge the icon from a copy at a fresh path.
- ⌃⌘F sent as a key chord did not enter full screen in one try. The menu item works. Recheck in round 2.

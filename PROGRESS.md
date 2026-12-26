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

Read this first after any restart. Then read `DECISIONS.md` (D10, D11) and the specs in `docs/`.

- Phase 1 is finished. The app is **Tell**, a blind test for motion. Evidence is in `UNIQUENESS.md`.
- Phase 2, design: three directions were rendered and compared. **Exam** was chosen (D11). `DESIGN_BRIEF.md` is rewritten for it. The all-states refinement is in `design/final/` (agent running). Icon candidates are in `design/icon/` (round three running; `stop` is the base).
- Phase 3, build: `TellCore` is done and committed (`966d371`), 112 tests pass, run by me. The app model and stage engine are being built from `docs/ENGINE_SPEC.md` (agent running). Screens come next, from `docs/APP_SPEC.md` and `design/final/`.

## How to build and test

- `xcodegen generate && xcodebuild -project Tell.xcodeproj -scheme Tell -configuration Debug -derivedDataPath ./dd build`
- `xcodebuild -project Tell.xcodeproj -scheme TellCore -derivedDataPath ./dd test`
- These, git, `sips` and `screencapture` need the sandbox disabled. Launch the app from the terminal tool with `open`, always with `--args -TellDataDirectory <project>/scratch/data` so no file is written outside the project.

## Next

1. View `design/final/out/sheet-a.png`, `sheet-b.png`, `sheet-c.png`. Critique. One fix round if needed. Commit.
2. Pick the icon, build the asset catalog, commit.
3. Verify the engine layer (build, tests, `-TellSelfTest`, launch), commit.
4. Screens layer: Bench, Test, Reveal first, then Limit, Logbook, Settings, menus, Help, Save Card, accessibility.
5. Phase 4: five full test and polish rounds, `ISSUES.md`.
6. Deliver: clean checkout build, README, `NEEDS_HUMAN.md`, screenshots.

## Known issues

- Nobody is at the machine, so no human has judged whether the motions feel different. This goes in `NEEDS_HUMAN.md`.
- No trackpad, haptics or ProMotion test is possible from here. The external display runs at a fixed 160 Hz.
- The Limit result headline differs between `design/REFINE_SPEC.md` ("You can feel 9%.") and `docs/APP_SPEC.md`. Use the short headline with the long sentence under it.

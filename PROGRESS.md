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
  - Layer 2 screens (Theme, Kit, chrome, Bench, Tell test, Reveal) being built by an agent from `docs/SCREENS_SPEC.md`.
  - Layer 3 spec written: `docs/SCREENS3_SPEC.md` (Limit, Logbook, Settings, Help, Save Card, menus, accessibility). Not started.

## How to build and test

- `xcodegen generate && xcodebuild -project Tell.xcodeproj -scheme Tell -configuration Debug -derivedDataPath ./dd build`
- `xcodebuild -project Tell.xcodeproj -scheme TellCore -derivedDataPath ./dd test`
- These, git, `sips` and `screencapture` need the sandbox disabled. Launch the app from the terminal tool with `open`, always with `--args -TellDataDirectory <project>/scratch/data` so no file is written outside the project.

## Next

1. When the layer 2 agent reports: build, test, run `-TellSnapshot` and `-TellSelfTest` myself, launch and drive the real app, look at the Dock icon, commit.
2. Launch a fresh agent on `docs/SCREENS3_SPEC.md`. Verify the same way, commit.
3. Phase 4: `ISSUES.md`, at least 5 full test, fix and polish rounds.
4. Deliver: clean-checkout build, README, NEEDS_HUMAN.md, final screenshots.

## Known issues

- Nobody is at the machine, so no human has judged whether the motions feel different. This goes in `NEEDS_HUMAN.md`.
- No trackpad, haptics or ProMotion test is possible from here. The external display runs at a fixed 160 Hz.
- The Limit result headline differs between `design/REFINE_SPEC.md` ("You can feel 9%.") and `docs/APP_SPEC.md`. Use the short headline with the long sentence under it.
- The first two plays right after launch had late frames in the self-test (20 ms and 69 ms gaps) and were voided. Look for the cause; check it does not happen on the first play of a real test.

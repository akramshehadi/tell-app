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

Phase 1 is finished (2026-12-26). Phase 2, design, is in progress.

- Chosen idea: **Tell**, a blind test for motion (idea 71). Evidence in `UNIQUENESS.md`, decision in D10 of `DECISIONS.md`.
- Prototype `proto/abx/` verified by me: unit checks pass, the live window plays A, B, X and advances a trial, the reveal image renders.
- `DESIGN_BRIEF.md` written.
- Running now: three mockup directions (Plate, Instrument, Exam) built from `design/MOCKUP_SPEC.md` into `design/<direction>/out/sheet.png`.

## Next

1. Look at the three contact sheets, compare, pick one, record why in `DECISIONS.md`, add the comparison to `DESIGN_BRIEF.md`.
2. Take the winner further: all states (first launch, empty, error, Limit test, history), light and dark, and the app icon.
3. Phase 3: xcodegen project, core logic with tests first, then the reveal.

## Known issues

- Reddit cannot be searched by the research tools. Say so in `UNIQUENESS.md`.
- VideoToolbox, screencapture, git, xcodegen and xcodebuild fail inside the command sandbox and run outside it.
- `otool` fails in the sandbox. Not needed now that Fine Print is dropped.

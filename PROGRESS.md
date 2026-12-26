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

- [x] Preflight
- [ ] Phase 1: invent and prove unique (in progress)
  - [x] 72 raw ideas in IDEAS.md across four passes
  - [x] 14 ideas researched, one file each in research/. 12 exist already (D4, D7 in DECISIONS.md)
  - [x] Prototypes run: Mondrian paint (weak), motion measurement (works, idea dropped), Sprout (stopped)
  - [ ] Live candidates: 71 blind test for motion (partial overlap), 72 Fine Print (research running), Mondrian (fallback)
  - [ ] Prototype riskiest tech + core interaction for the top 2 or 3 survivors
  - [ ] Choose one, write UNIQUENESS.md
- [ ] Phase 2: design
- [ ] Phase 3: build
- [ ] Phase 4: test, fix, polish (5+ rounds)
- [ ] Deliver

## Next

Read `research/fine-print.md` when it lands. Prototype the blind test for motion and Fine Print (if it survives). Judge, commit to one, write UNIQUENESS.md.

## Known issues

- Reddit cannot be searched by the research tools. UNIQUENESS.md must say so.
- VideoToolbox encode and decode fail inside the command sandbox. Run `proto/motion` tools with the sandbox disabled.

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

Phase 1, fourth research round (2026-12-26).

- 72 ideas written in `IDEAS.md`. 15 researched, 13 exist already (`research/*.md`, D7 to D9 in `DECISIONS.md`).
- Fine Print (idea 72) dropped. updiff and Teardown do the same thing.
- Going forward: idea 71, the blind test for motion, working name Tell. Its core was not found in the first hunt (`research/abx-motion.md`).
- Running now: a narrower second prior-art hunt (writes `research/abx-motion-2.md`) and the prototype in `proto/abx/`.
- Checked: Apple's `Spring.value(target:initialVelocity:time:)` matches the textbook formula to 2e-16 (`proto/abx-probe/spring.swift`). The main display runs at 160 Hz fixed, the built-in one at 24 to 120 Hz (`proto/abx-probe/disp.swift`).
- `DESIGN_BRIEF.md` drafted early for Tell. It is a draft until the idea is committed.
- Mondrian (idea 24) is the second prototyped survivor, kept for the comparison only.

## Next

1. Read `research/abx-motion-2.md` when it lands. If the narrow product exists, go back to inventing.
2. Verify the `proto/abx` prototype myself: `bin/abx --unit`, then `--selftest` and `--overlay` outside the sandbox, then drive the keys.
3. Judge Tell against Mondrian, commit to one, write `UNIQUENESS.md`, commit to git.
4. Phase 2: three rendered mockup directions, pick one, icon.

## Known issues

- Reddit cannot be searched by the research tools. Say so in `UNIQUENESS.md`.
- VideoToolbox, screencapture, git, xcodegen and xcodebuild fail inside the command sandbox and run outside it.
- `otool` fails in the sandbox. Not needed now that Fine Print is dropped.

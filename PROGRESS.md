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
  - Round 1 findings (18 items) fixed by one implementer, verified by me (build clean, 182 tests, self-test, 49 snapshots) and committed as 06d8c44. Frame survey: 1 late frame in 18343 over 200 plays at 160 Hz.
  - Round 2 hand test done by me on 2026-12-26 in dark and light: cut-short notice, focus marks, no Format menu during a test, a whole 12-round Tell test, old Logbook entry with the 800 pt fallback, Run again, End test, bad input (bad curve, 178 characters, CSS keyword), Undo in the spec field, rapid key mashing, Settings 12 and 24, Save Card panel, Copy result, minimum window with a wrapped spec field, relaunch restore. Idle 0.0% CPU, 116 to 127 MB. No error lines in the log.
  - Round 2 performance, measured by me: a second 200-play survey had 0 late frames in 18384 at 160 Hz (worst gap 6.3 ms against a 6.25 ms period). Memory fell from 107 MB to 51 MB over the run, so no growth. About 2% CPU while playing.
  - Round 2 findings are rows 32 to 59 in `ISSUES.md` (my hand test plus the designer and first-time-user reviews). All sent to one fresh implementer as items F1 to F4, L1 to L7, S1 to S4, W1 to W6, plus a layout report in `-TellSnapshot` that fails when content does not fit its window. Its work was verified by me and committed.
  - To do after it reports: verify build, tests, self-test, `layout-report.json`, snapshots as montages and the real app myself, close issues, commit, then round 3.

## How to build and test

- `xcodegen generate && xcodebuild -project Tell.xcodeproj -scheme Tell -configuration Debug -derivedDataPath ./dd build`
- `xcodebuild -project Tell.xcodeproj -scheme TellCore -derivedDataPath ./dd test`
- These, git, `sips` and `screencapture` need the sandbox disabled. Launch the app from the terminal tool with `open`, always with `--args -TellDataDirectory <project>/scratch/data` so no file is written outside the project.

## Next

Read this first after a restart. State on 2026-12-26, evening.

Rule for every test launch: pass `-TellDataDirectory` with a path inside the project. A plain launch writes to the user's `~/Library/Application Support/Tell/`. That folder holds one Logbook entry from a Phase 3 hand test. It was left in place because deleting it needs the user's consent.

The screen is locked. The real app refuses clicks and keys until the user unlocks it, and I must not unlock it. Screenshots, `-TellSnapshot`, `-TellSelfTest` and `-TellFrameSurvey` still work. The self-test now presses the header links, the keys, the menu items and runs a test at the minimum window size (commit 8cbada6).

The `video/` folder is not mine. It appeared on 2026-12-26 between 17:56 and 18:02. Do not edit, stage or commit it. Stage files by path, never with `git add -A`.

Round 3 is done and committed as 3ad33f0 (rows 69 to 90 closed, 219 tests, 85 snapshots, self-test clean).

Round 4 is done and committed (rows 93 to 111 closed, D20 and D21, 226 tests, 87 snapshots in `scratch/snap17`, self-test clean in `scratch/selftest16.json`). It was not a clean round: both reviews said no, so round 5 is required.

The self-test and the frame survey hang when the display is asleep. Start `caffeinate -u -d -t 400` in the background first.

Round 5 is done and committed (rows 113 to 128 closed or dismissed, D22 and D23, 246 tests, 90 snapshots in `scratch/snap19` with no layout problems, self-test clean on 5,000 entries in `scratch/selftest23.json` and `selftest25.json`). It was not a clean round, so round 6 is required. Row 129 is open: one self-test run crashed inside CoreText, it did not come back in two more runs, and I could not find the cause. It goes in the README.

`scratch/runself.sh <n> <data dir or -> [build dir]` runs a self-test with `caffeinate` and prints the failed checks. An Address Sanitizer build (`dd_asan/`) never gets past its own start-up on this machine, so do not wait for it. Delete `dd_asan/` at the deliver step.

2. Round 6 is done (rows 130 to 139, D26). Two new reviewers found no functional bug and no embarrassing visual flaw, so the rounds stop here. Eight flaws were fixed after the round and checked by me in `scratch/snap22`: build with no warnings, 257 tests, 91 screenshots, no layout problems.
3. Deliver is done (D27). Commits b1b5259 (round 6) and d6c5c93 (README and screenshots), plus the deliver commit after them. A fresh clone in `scratch/clean1` built in Release with no warnings, passed 257 tests, wrote 91 snapshots with no layout problem and passed the 16-check self-test. That build is copied to `build/Tell.app` and was seen to launch. Every DELIVER item was checked: source and `Tell.xcodeproj`, the built app, `screenshots/` with the icon, `README.md` with the NEEDS_HUMAN items, `DESIGN_BRIEF.md`, `UNIQUENESS.md`, `ISSUES.md`, `DECISIONS.md`.
4. Hand checks owed if the screen unlocks are `NEEDS_HUMAN.md` item 7.
5. The push. The user asked on 2026-12-26 to push the repository to `git@github.com:akramshehadi/tell-app.git` with the akramshehadi identity and SSH key. Before the push the history was rewritten (D25): every commit now carries that identity, and the private address, the home folder path and a 2.8 MB file of manual pages are gone from every commit. The old history is the local ref `refs/backup/pre-publish`. Never push it. Push `main` only. Never stage `video/`. **Done.** `main` is on GitHub at 6b5a319 plus the commit that records this line. A fresh clone from GitHub built in Release with no warnings and passed 257 tests. Later pushes: `git push origin main`, nothing else.

## Known issues

- Nobody is at the machine, so no human has judged whether the motions feel different. This goes in `NEEDS_HUMAN.md`.
- No trackpad, haptics or ProMotion test is possible from here. The external display runs at a fixed 160 Hz.
- The Limit result headline differs between `design/REFINE_SPEC.md` ("You can feel 9%.") and `docs/APP_SPEC.md`. Use the short headline with the long sentence under it.
- A play can still drop one frame now and then on the 160 Hz display (2 of 14 in one self-test). It is discarded and replayed. Measure the rate in Phase 4 round 1 (issue 1).
- The Dock caches a generic icon for the `dd/` build path. Judge the icon from a copy at a fresh path.
- The full screen shortcut is the system Globe-F, which my tools cannot press. The menu item works. In `NEEDS_HUMAN.md` as item 6.

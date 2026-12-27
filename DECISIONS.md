# DECISIONS

Choices made without the owner present, newest last.

## D1. "Subsession for each phase" means subagents with fresh context

The brief asks for a subsession per phase and also says never to end the turn. Separate app sessions report back only after this session stops and waits, and they would need their own permission grants with nobody there to give them. Each phase therefore runs its heavy work in subagents that start with fresh context and report back into this session. The main session keeps the judgment calls (idea, design direction, acceptance) and verifies every result itself.

## D2. No dependency on Apple Intelligence

The on-device language model reports "Apple Intelligence is not enabled" on this Mac, and enabling it is a system setting the brief forbids touching. Any idea whose core needs FoundationModels could not be tested here, so the core must rest on frameworks that work today (Vision, NaturalLanguage, SoundAnalysis, Core ML, Accelerate, Metal).

## D3. Core experience must not need a permission prompt

Nobody can click Allow. Ideas whose core needs camera, microphone, screen recording, Accessibility or Full Disk Access cannot be tested end to end, so they lose to ideas that work on user-chosen files, the app's own windows, or unprivileged system signals.

## D4. Five of the first six shortlisted ideas were dropped on evidence

Each research report is in `research/`. The rule from the brief was applied as written: when something offers the same core experience, the idea goes, and better styling does not rescue it.

| Idea | Verdict | What already does it |
|---|---|---|
| Regrow | dropped | nca.wesleymaa.com trains a neural cellular automaton on your own image in the browser and lets you damage it |
| Postmark | dropped | Download Detective, FindGlance and MacEx browse files by the site they came from |
| Weights microscope | dropped | LLM Microscope shows model files one pixel per weight |
| Choir | dropped | Singing Voice Studio and Vocalotron sing with the Mac's voices. My own probe also showed that `say` no longer honours TUNE input on macOS 26 |
| Sprout | dropped | LabLLM and Language Model Builder train a from-scratch model on your own text on a Mac with live samples |
| Mondrian | survives, weak | IOGraph is the same genre for the mouse. Nothing found for window geometry |

Sprout was my favourite, and the pet framing with a scrubbable life was not found anywhere. That is packaging over an existing core experience, so it does not count. I stopped its training prototype unfinished.

## D5. No downloads and no third-party packages

Nobody is here to approve a download, so the app uses only what ships with macOS and Xcode. This also removed any idea that needs a downloaded model.

## D6. The second round of ideas starts from the audience, not from spectacle

"Watch a network learn" demos are plentiful. The brief describes people who notice a badly timed animation, so the third pass in `IDEAS.md` looks for instruments those people lack. Draw-to-find SF Symbols was researched first and dropped (Apple shipped it in December 2026). Motion eyedropper and Alignment spellcheck are in research.

## D7. Five more candidates dropped, one judged weak (2026-12-26)

| Idea | Outcome | Evidence |
|---|---|---|
| Motion eyedropper | Dropped. Same core experience exists. | Motion's own "Motion Eyedropper" announcement and open-source spring fitters, `research/motion-eyedropper.md` |
| Alignment spellcheck | Dropped. Exists as an open-source script. | `research/nitpick.md` |
| Blacklight for documents | Dropped. Aburidashi has the same promise and metaphor. | `research/blacklight.md` |
| Ink golf | Dropped. Nibly runs the same daily least-ink loop. | `research/ink-golf.md` |
| Mondrian | Kept as a fallback only. The prototype painted 18 windows from 8 apps as three or four stacked rectangles, because most windows on this display are maximised. It is also close to the wallpaper genre the brief excludes. | `proto/mondrian/day-small.png` |

The motion measurement prototype works (22 synthetic clips, worst spring error 0.19% outside low-contrast fades). The idea is still dropped, because accuracy is execution and the brief asks for an unfound core experience. The measurement code stays in `proto/motion/` as a possible test instrument for any app that renders animation.

## D8. What the dropped ideas have in common

Twelve of thirteen researched ideas already exist. Each could be built as a web page or a command-line script in a weekend, and in 2026 agents have built most of those. The fourth pass therefore looks for experiences that need something a script cannot give: frame-accurate native rendering, or a record that builds up on one Mac over time.

## D9. Fine Print dropped, the blind test for motion goes forward (2026-12-26)

Fine Print (what an app update really changed) exists as updiff and Teardown, both found in `research/fine-print.md`. That makes 13 of 15 researched ideas taken.

The blind test for motion is the one idea whose core was not found. Blind tests exist for frame rate, input latency and recorded video files. No tool was found that blind-tests easing, spring parameters or duration from a typed spec. It also fits the audience in the brief more directly than any other idea: people who notice a badly timed animation. A second, narrower prior-art hunt is running (`research/abx-motion-2.md`) and a prototype is being built in `proto/abx/`.

Mondrian stays as the second prototyped survivor for the comparison the brief asks for.

## D10. Committed to Tell, the blind test for motion (2026-12-26)

The second prior-art hunt (`research/abx-motion-2.md`, 44 new queries) found one close neighbour, Hapture, an Android spring playground with a guess-the-preset game. Nothing found takes your own specs, runs ABX against a hidden X, gives a statistical verdict, or measures a personal threshold for interface motion. I read that as partial overlap and commit. `UNIQUENESS.md` has the full comparison.

What the prototype showed (`proto/abx/`, checked by me):

- `bin/abx --unit` prints ALL PASS. 12 of 12 gives p = 1/4096, 9 of 12 gives 0.073.
- I drove the live window. A, B and X play, and answering with 1 moves from trial 1 to trial 2 of 12.
- The reveal image works as a signature moment. For response 0.35 against 0.30 it marks the largest gap, 75 pt at 100 ms, on an 800 pt travel.
- A key pressed while a motion plays is ignored in the prototype. The real app must make plays interruptible.
- The display link ran at 160 Hz on this display and ignored a 60 to 120 Hz request. The app must report the rate it gets and not assume one.
- A strobe exposure per frame is too dense at 160 Hz. The plate must sample at fixed time steps.
- Frame timestamps are targets, not proof of presentation. The app may say a frame was late. It may not say every frame was shown.

Scope decisions:

- Two tests. **Tell** is ABX on two specs. **Limit** is an adaptive staircase that finds the smallest difference a person can feel.
- Verdicts have three levels. p at or below 0.05 reads "You can tell." A score near chance reads "You were guessing." Anything between reads "Too close to call." and offers a longer test that starts fresh. Trials are never pooled after the fact, because that inflates false positives.
- The drag-and-release mode is left out. Hapture has it, and it cannot be tested without a person at the trackpad.
- A preference exam is left out. It is a different product.

## D11. Visual direction: Exam, with two grafts (2026-12-26)

Three directions were rendered from the same screen list (`design/MOCKUP_SPEC.md`) and compared from their contact sheets (`design/<name>/out/sheet.png`).

| Direction | Strongest thing | Weakest thing |
|---|---|---|
| Plate (chronophotograph, serif verdict) | The reveal. Object-shaped exposures that build from faint to solid look like a real multiple exposure. | Bench and test screens read as an ordinary dark app. The bench is a row of rounded cards, which the brief forbids. |
| Instrument (Braun panel, paper tape) | The result printed on a paper tape makes Save Card literal. The orange Begin key. | Dark finish reads as generic dark UI. Depth cues are faint. Keys and panels are rounded cards again. Skeuomorphic detail is costly to make convincing and adds nothing to the test. |
| Exam (Swiss print, paper and ink, one vermilion) | Identity. A, B and X are the controls and they are the keys you press. The verdict as a headline is an image people would share. Flat ink on paper can be built precisely in SwiftUI and holds at any window size. | Exposures drawn as thin bars lose the multiple-exposure idea. Bench is airy in its lower third. The count is stated twice on the reveal. |

Chosen: **Exam**. It is the only one where the look comes from the idea (an eye chart for motion) on every screen and not only on the reveal.

Grafts taken from the others:
- From Plate: exposures are the stimulus object itself, building from faint to solid, with dashed outlines at the largest gap.
- From Instrument: a ruler under the stage, and the result laid out as a printable slip, which is what Save Card exports.

Dropped from the brief draft: the New York serif verdict. One grotesque family (Helvetica Neue, which ships with macOS) carries display and text, SF Mono carries specs and numbers.

Colour logic: vermilion always means the unknown or the finding (X, the full stop of the verdict, the gap bracket, a focused field). Amber and blue appear only once the test is over, for A and B, and are always doubled by a label and position.

## D12. Icon: the T with a full stop that has just arrived (2026-12-26)

Ten candidates were rendered over three rounds (`design/icon/out/sheet.png`, `sheet2.png`, `sheet3.png`).

- `plate` (two rows of exposures with a bracket) is the most literal and turns to texture below 64 px.
- `x` and `trail` (a vermilion X) read as a close or error button. That is the wrong first impression for a tool whose job is trust.
- `stop` (ink tile, paper T, vermilion square full stop) is the strongest mark and holds at 32 px, but says nothing about motion.
- Ghost copies of the T (`stop-trail`, `stop-outline`) fused into a staircase.
- `stop-run-2` keeps `stop` exactly and adds two faint earlier exposures of the square under the T's left arm. The full stop becomes the stimulus that has just come to rest. At 32 px the ghosts fade to almost nothing and the icon is `stop`.

Chosen: `stop-run-2`. The staged icon set is in `design/icon/appiconset/`. It still has to be judged in the real Dock.

## D13. Layer 2 screens: where the build differs from the mockups (2026-12-26)

- The Bench header carries Examples and Logbook. The mockup had a context echo there, which says nothing on a screen that has no test yet.
- Settings live in a standard Settings scene and not in the main window. That is where a Mac user looks.
- A play that dropped a frame is discarded and the user is told, with a setting to turn this off. A blind test must not count a stimulus the display did not show properly. The rule stays strict (a gap over 1.5 frames) until round 1 measures how often it fires.
- The icon was judged in the real Dock next to the user's other apps and holds up. `stop-run-2` stays.

## D14. Relaunch and the empty Bench (2026-12-26)

- The app restores the last pair of specs on relaunch. Someone tuning one animation comes back to the same pair, and an empty Bench makes them start from nothing.
- If there is nothing to restore, the fields are empty and calm. An empty field shows a one-line prompt, never an error. Errors are for text that was typed and cannot be read.
- The reveal plate gets a travel axis in points and a caption that says how far apart in time the exposures are. A time axis under a picture of positions was misleading.

## D15. Layer 3 choices kept (2026-12-26)

- Plain-letter and arrow keys (A, B, X, the arrows) are handled by a key monitor, not as menu key equivalents. A menu equivalent would steal the letters from the spec fields. The Test menu still lists the actions so they can be found.
- Begin is Command-Return from the menu. Return alone still begins from a spec field.
- The Limit footer is one line, `ROUND N · REVERSAL M OF 8`. Reversals are the real progress of a staircase. A round count alone would promise an end that is not known.
- Undo is honest about what it can do. In a Tell test it steps back one answer. In a Limit test it is off, because undoing an answer would let the user steer the staircase. Deleting a Logbook entry can be undone and redone.
- The empty Logbook is one grey line and one action. No illustration.
- Exposures on the dark plate went from 0.28 to 0.62 opacity. They were not legible on the dark ground.
- The Save panel opens in the data directory when one is given on the command line, so test runs stay inside the project. A normal launch uses the system default.
- The computer-use tool refuses to press Save in a Save panel it cannot read the folder of. The panel was seen with the right name and folder, and the write itself is covered by the self-test. Pressing Save in the real panel goes in `NEEDS_HUMAN.md`.

## D16. Round 1 wording and behaviour choices (2026-12-26)

- The p-value is shown as "BY LUCK ALONE 39%" on the result and as LUCK in the Logbook. Both reviewers read "P" and "p = 0.387" as jargon. The exact p stays in the copied text, where people who want it will look.
- "You were guessing." and "Too close to call." carry a second sentence that says what the verdict means for the person. A verdict with no consequence read as a scold.
- A play counts only once its motion has settled. A play cut short by the next key shows "A was cut short. Play it again." Counting a motion nobody saw to the end would make the test lie.
- A Limit test stops early at the floor (8 right in a row at the smallest step) and at the ceiling (5 wrong in a row at the largest). Forty rounds of a test that cannot move is a punishment, and the result says which wall was hit.
- Window titles use a middle dot ("Tell · Bench").
- Full screen keeps the system shortcut (Globe-F). Adding a second, private shortcut would fight the system menu item.

## D17. Round 2 wording and behaviour choices (2026-12-26)
- The test picker reads "Blind test" and "Limit". "Tell" is the app's name only. A first-time reader met "Tell" as brand, header label and test name and could not tell which was meant.
- "Turn" replaces "reversal" everywhere a person reads it. The definition lives in the Bench footnote and in Help.
- "CHANCE BY GUESSING" (short form "CHANCE") replaces "BY LUCK ALONE". This supersedes the D16 wording. "By luck alone 61%" read as "I was 61% lucky".
- `x` plays X, beside Space. A person who sees a tile named X presses X.
- Run again from the Logbook loads that entry's pair into the Bench, so ending the test lands on the pair just tested.
- The ceiling headline is "Not felt at 100%." with the vermilion stop like every other verdict.
- The Limit Bench says "Uses spec A only. B is A with the duration changed."
- The line that says what Tell is shows on a first launch only, until the specs are edited. A returning user does not need it and the Bench is tight at 860x580.
- Snapshot mode writes `layout-report.json` and fails loudly when a view leaves the window. Clipped bars were found by eye twice, so the check is now structural.
- Each round's X is an independent coin flip, not a balanced shuffle. Balancing would let a person count answers and guess the last rounds, which would break the binomial verdict.

## D18. The Bench never opens blank (2026-12-26)

- This replaces the second point of D14. The user opened the app, found a grey Begin and could not start. A blank Bench at launch is a dead end, however calm the prompt is.
- A launch with nothing saved, or with both fields saved empty, opens on the first example pair. A Bench with text in either field is restored as it was.
- The line that says what Tell is now shows whenever the Bench opened on the example, not only on a first launch. This replaces the matching point of D17. The reason is the same one: that person has nothing of their own on the Bench yet.
- Clearing both fields during a session still leaves a blank Bench with a grey Begin. That state is the user's own edit, and Examples is one click away.
- Every launch of the app by a test run passes `-TellDataDirectory` with a path inside the project. One Phase 3 hand test did not, and it wrote to the user's own data folder.


## D19. Round 3 review choices (2026-12-26)

Both round 3 reviews said no. The designer's reason was that the layout only holds at the default window size. The first-time user's reason was vocabulary. These are my calls on the points where the two reviews, or this round and an earlier one, pull apart.

- **The Bench chart is always there.** Its frame and axes draw even when a spec is blank or cannot be read, with one line that says why a curve is missing. A void in the middle of the main screen is worse than an empty chart.
- **A spec is one line.** It scrolls while you edit it and ends in an ellipsis when you do not. A spec that wraps in mid expression stops looking like code.
- **Headline figures are display type.** The four big numbers on a result are set in Helvetica Neue Bold with tabular figures. Specs, readouts, table values and axis labels stay SF Mono. The brief said all numbers are mono. I amended it, because the big figures are the second thing you read after the verdict and belong to its voice.
- **Selection in the Logbook is two heavy rules, not a slab.** Round 2 hung the slab 12 pt outside the margins to keep the text flush with the title. Round 3 called the overhang a flaw. Both complaints go away without the slab.
- **Every screen but the test has a way out in the header.** The right end of the header is the navigation slot. It says LOGBOOK on the Bench and BENCH on the Logbook and on results. The first-time user could not find the way back.
- **Begin starts on column 7.** The Bench is set in two halves and Begin now fills the right one, under the test choice and where the answer buttons sit on the next screen. The reason Begin is disabled moves inside the button.
- **The guessing verdict stops short of "the same motion".** Twelve rounds show that you could not tell two motions apart. They do not show that the motions are the same.
- **A Limit result has four figures.** The fourth is the smallest change that was tried. It makes the stat dividers meet the four actions below.
- **Not changed.** Amber A and blue B appear only on results (D11). "DISPLAY 160 HZ" stays, since it is measured. The word "exposures" stays, with its interval spelled out.

## D20. Round 4: the smallest window grows to 860x640

Two designer reviews in a row said the verdict loses its rank in the smallest window. Round 3 shrank the stat numerals under it. Round 4 found it smaller than the Logbook title. The cause is height: at 580 pt the plate, the stats, the rounds and the actions leave about 40 pt for the line the whole app exists to print. I chose to raise the minimum height to 640 pt and give all of the gain to the verdict, with a floor of 56 pt. The alternative was to drop the rounds strip or the stats at the small size, which removes evidence from the result. The default display mode of every Mac laptop I know of that runs macOS 14 gives about 800 pt of height. That is from memory, not measured, and a scaled "larger text" mode can be shorter.

Also decided here. A spec that does not fit its field is set smaller, down to 11 pt, before it is cut with an ellipsis. Round 3 chose one line over wrapping and that stays. The "Furthest apart" label keeps its free-ground placement and gains a paper backing, which can only cover gridlines because the ground under it is free of curves. The gap bracket on the plate is drawn at the moment of the largest gap, not at the nearest exposure. The third Limit figure is the threshold in its own unit (52 ms) where there is one, since the headline already gives the percentage.

## D21. Round 4 follow-ups

- **The spec field rests at 10.5 pt in the smallest window, not 11.** The longest example spec is 45 characters. At 11 pt it needs about 310 pt and the field is 304 pt wide. Losing half a point keeps `dampingFraction` readable, which is the part that differs between A and B. The stock 2 pt cell inset is gone for the same reason.
- **The Limit caption reads "the smallest you can feel".** The longer "the smallest change you can feel" wrapped at 860 pt. One wording at every size beats a size-dependent one. Help keeps the full sentence.
- **A pair of side-by-side buttons shares one label size.** "End test" and "Keep going" each fitted their own width, so they came out at different sizes. The pair now takes the smaller of the two.
- **Frame timing is reported as measured, not as clean.** Two surveys with the screen locked and other apps busy each found 2 late frames in about 18,400. Two earlier surveys found none. The engine replays any play that had a late frame, so I kept the design and wrote the numbers into the README instead of chasing a quieter run.

## D22. Round 5: the honest verdict, and what I did with it

Two fresh reviewers read the 87 screenshots of `scratch/snap17`. The first-time user understood the app from the Bench alone (85% sure after one screen, 95% after eight), checked every number against the others and found none wrong, and said they would show a friend the card. The designer's verdict was harder. Quoted: "competent with one remarkable idea, not yet remarkable as a whole". The remarkable part is the exposure plate and the card made from it. The weak part is the edge of the app: a note that collides with a rule on one plate, an end-test question that contradicts its own footer, a chart label that wanders, and Limit results at the ceiling and floor that read like leftovers.

The brief says that if the app works but is not remarkable I must say so and redesign or return to Phase 1. I say so here. I did not return to Phase 1, for one reason I can point to. Both reviewers, with no knowledge of each other, named the same thing as the reason to keep the app: the blind test and the plate. Nothing they criticised is the idea. Every flaw is in a place where the idea is not on screen. A new idea would throw away the part that works to fix parts that are cheap to fix.

So round 5 became a repair round on the named flaws (issues 116 to 127) and round 6 must be read by two new reviewers before I may call the app done.

Decided against, with reasons:

- **The over-long spec field stays as it is (issue 123).** A spec too long for the field is set smaller, then cut. The designer wants a second line or a scrolling field. A real spec is under 50 characters. The 31-number case is bad input, the line under the field already says what is wrong, and a field that changes height would move the chart.
- **"Below 0.5%" stays beside "Display 160 Hz".** The user asked how a 2 ms change can be felt on a 6.25 ms frame. It can be: a shorter duration moves the object in every frame, not only the last one. The floor is reached only after eight right answers in a row, and the screen says so.
- **The fourth result action keeps three meanings.** "Make it harder" after a clear result, "Run 24 rounds" after a close one, "New test" after guessing. One slot that offers the next sensible step beats three permanent buttons of which two are wrong.
- **Captions stay in SF Mono.** The designer would set prose in Helvetica and keep mono for numbers. The Exam direction (D11) uses mono for everything an examiner would type. Changing it now would change every screen for a taste call that one of two reviewers made.
- **No on-screen hint for Command-Z.** Undo is where a Mac user looks for it, in the Edit menu, and Help lists it. The test screen already carries four key hints.
- **Selection in the Logbook stays two rules (D-line from round 3), but drawn over the row.** The rules had changed the row's height and were too heavy in dark. The idea was sound and the drawing was wrong.

## D23. Round 5 fixes: two places where the build differs from my brief

I briefed an implementer on issues 116 to 127 and checked the result myself (build, 246 tests, 90 snapshots in `scratch/snap19`). Two things came back different from what I asked for. I keep both.

- **The Limit statement on the Bench is two lines and no longer says "Say which was quicker."** It reads "You will see two plays, A and B." and "Both are your spec, one of them altered." A third line does not fit at 860 by 640 without moving Begin, and the test screen asks the question itself in 44 pt ("Which was quicker?" or "Which was bouncier?"). The Bench line now says what will be shown, the test screen says what to answer.
- **The Limit note sits above the rule, in the B column.** "Spec A only, played twice, one play changed." stands under the Duration and Bounce choices, where spec B's readout stands in a blind test. That keeps the rule under the specs at the same height in both modes, which was the point of issue 119. `LayoutReport` now fails a snapshot run if the two rules differ.

## D24. The Xcode project is checked in

The brief asks for "full source and Xcode project". Until now `Tell.xcodeproj` was generated from `project.yml` by xcodegen and ignored by git, so a clean checkout could not be built without installing a tool. The generated project holds no user paths and no user state (I searched it for the home folder and the account name and found neither), so it is now committed. `project.yml` stays the source of truth. After adding or removing a source file, run `xcodegen generate` and commit the result. The final clean-checkout build uses the committed project as it is, without xcodegen, to prove that it works.

## D25. How the push to GitHub is done

The user asked, on 2026-12-26, for the finished repository to be pushed to `git@github.com:akramshehadi/tell-app.git` with the akramshehadi identity and SSH key. That request overrides the brief's "do not publish or upload anything" for this one push. Three choices follow from what is on the machine.

- **The remote is reached through the SSH host alias this Mac has for that identity.** It is the same repository. The alias makes git use the key, the name and the address that belong to the akramshehadi identity.
- **The commits are re-authored before the push.** The machine's git settings forbid commits without an explicit identity, so at preflight I set a local name and a private e-mail address to be able to commit at all. Every local commit carried that private address. Publishing it would leak it. Nothing had been pushed, so author and committer on all commits are rewritten to the akramshehadi identity (a GitHub no-reply address) and the local override is removed. The old history stays in a local backup ref that is never pushed.
- **Only `main` is pushed.** No tags, no backup ref, and the `video/` folder, which is not mine, is never staged.

Three more things were taken out of the history in the same rewrite, because a push is hard to take back.

- **The absolute path of this project folder** in `design/MOCKUP_SPEC.md`. It named the local account. The paths are now relative.
- **The notes about this Mac's SSH and git configuration** that an earlier version of this entry and of `PROGRESS.md` held. They describe the machine, not the app.
- **`proto/sprout/corpus/man.txt`**, 2.8 MB of this Mac's manual pages joined into one file. It was the training text for the Sprout prototype, an idea that was not chosen. The text belongs to Apple and to many other authors, so it is not mine to publish. The file stays on disk, git ignores it, and `proto/sprout/train.swift` still finds it there. Any large plain-text file works in its place.

Commit ids cited in the documents and in one commit message were rewritten to the new ids by the same script, so they still resolve. The script is `scratch/scrub.py`, run by `scratch/publish_rewrite.sh`. I ran it on a throwaway clone first and checked the result before touching the real repository: 25 commits, one identity, the same dates and subjects, and no commit whose files or header hold the private address, the home folder path or the configuration notes. The source tree did not change, so the clean-checkout build of D27 still stands for it. The history from before the rewrite is kept in the local ref `refs/backup/pre-publish`. It must never be pushed.

**Outcome, measured on 2026-12-26.** The remote was empty before the push. `git push -u origin main` exited 0. `git ls-remote origin` then showed `refs/heads/main` at 6b5a319, the same id as local `main`, and no other ref. A fresh clone from GitHub into `scratch/remote1` held 26 commits and 273 files, one author and committer address, and no `video/`, `scratch/`, `build/` or corpus file. From that clone the Release build succeeded with no warnings and the 257 tests passed. No force push was needed.

## D26. Round 6: the stop condition is met, and what I still changed

Two new reviewers read the 90 screenshots of `scratch/snap19`. Neither had seen the app before.

- The first-time user found no blocker, 12 points of friction and 24 nits. They understood the blind test in ten seconds, said they would open the app again and would show a friend the card. They did not understand Limit without Help.
- The designer found nothing embarrassing: 7 flaws and 3 nits. Quoted: "Remarkable, not merely competent; the test screen, the reveal and the exposures plate could stand next to an Apple Design Award winner", and also "not finished at the edges: the minimum window, Help and one inconsistent annotation". They rechecked every binomial figure, every gap figure and the Limit arithmetic and found them right.

The one thing both called wrong on a result screen ("TURNS 3" over seven changes of direction) was a hand-typed snapshot sample, not app logic (issue 130). So round 6 found no functional bug and no embarrassing visual flaw, which is the brief's condition for stopping the rounds.

I fixed the flaws anyway (issues 130 to 137) and checked each fix myself in `scratch/snap22`: build with no warnings, 257 tests, 91 screenshots, no layout problems, self-test clean. I did not run a seventh pair of reviewers on these fixes. They are eight small drawing and wording changes, each one seen by me in the screenshot the reviewer named.

Reversed from D22:

- **The selected Logbook row now carries a vermilion square in the margin.** D22 kept two rules as the only mark. Two more reviewers who had never seen the app read the rules as a table division. Four readers out of four is evidence, not taste.

Changed in behaviour:

- **A fresh result links to the Logbook, not the Bench.** The header already said "Kept in the logbook". File > New Test, Command-N, Command-1 and the result's own action row still lead to the Bench.

Decided against, with reasons:

- **Limit keeps calling its two plays A and B.** Naming them "base" and "changed" would tell the user which is which, and the test is blind.
- **"1 of 8 turns" stays in the footer.** The line beside it now defines a turn, and how a run ends is in Help.
- **The exposure interval is explained in Help only.** The plate is the one place where a caption would sit on top of the picture.
- **Still no on-screen hint for Command-Z** (D22).
- **The plate keeps colour for A and B, the Bench keeps solid and dashed** (D11). Colour is held back for results so that the Bench and the test stay black, white and one red.
- **"the smallest you can feel" stays** (D21). The longer wording wraps at the smallest window.

The verdict I stand behind: the blind test, the reveal and the plate are the remarkable part and two independent pairs of reviewers said so. Limit is correct and useful but needs Help to be understood. Help, Settings and the Logbook list are plain. The README says this.

## D27. Deliver: real window captures, the built app, and what "launched" means here

The screen stayed locked to the end. Three things follow.

- **Screenshots.** DELIVER asks for screenshots of the real running app. A capture by window id (`screencapture -l`) works on a locked screen, so `screenshots/window/` holds nine captures of the real window, taken while the self-test drove the app. They are dark mode and 1x because that is what the Mac and the display were. I did not change the system appearance to get light captures, since that is a settings change. Light mode and 2x are shown by the snapshot-mode images, and `screenshots/README.md` says plainly which images are captures and which are drawn by the app's snapshot mode.
- **The snapshot stand-in title bar lost its title** (issue 140). Comparing the two kinds of image showed that the stand-in drew a title the real window never shows.
- **The built app** is `build/Tell.app`, a Release build from a fresh `git clone` of this repository with the committed `Tell.xcodeproj` and no xcodegen step. Measured on that build: no warnings, 257 tests pass, the snapshot run writes 91 files with no layout problem, the self-test passes 16 checks, and a plain launch with `-TellDataDirectory` shows the Bench with Begin enabled at 0.0% CPU. The binary is not committed. Git ignores `build/`.

"Launched and checked" therefore means launched and driven by the app's own self-test and seen in window captures. It does not mean a person or a pointer clicked through it after the screen locked. The four hand checks in `NEEDS_HUMAN.md` item 7 are still owed.


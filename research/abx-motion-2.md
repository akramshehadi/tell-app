# Prior art, second pass: the narrow motion-ABX product

Date: 2026-12-26. Companion to `abx-motion.md`.

**Headline:** the first pass said nothing blind-tests springs from specs, and saw nothing blind-testing spring parameters. The second half of that no longer holds. **Hapture** (Android) has a blind spring game where you drag and release two unnamed springs and identify one.

"Fetched" means the page or file was read through a summarising fetch tool. Nothing was installed or run, so "verified" means verified from text or source, not from using the product.

## 1. Searches run

Web search (US-only). A venue in brackets means a domain filter was applied.

1. `which easing is which blind comparison study participants could not distinguish easing functions UI transitions`
2. `preferential Bayesian optimization animation easing curve design pairwise preference`
3. `tune spring animation by preference not sliders "better one or two" choose A or B until converge`
4. `eye exam for animation: optometrist style spring tuner outputs SwiftUI code`
5. `spring bounce perception threshold demo "can you feel" 300ms vs 320ms interactive staircase test your animation sensitivity`
6. `drag and release spring comparison blind feel test interactive fling two springs which one is A`
7. `game feel tuning by pairwise comparison jump curve blind test tool interactive evolutionary design`
8. `github agent skill blind A/B animation timing user picks which version feels better then writes spring values`
9. `iOS app which spring do you prefer swipe to choose generates SwiftUI animation code` [apps.apple.com]
10. `Product Hunt find your perfect easing by picking between two animations` [producthunt.com]
11. `Show HN I made a test of whether you can feel the difference between animation durations` [news.ycombinator.com]
12. `Figma community plugin compare two prototype animations blind vote easing variants` [figma.com]
13. `interactive perceptual study animation timing just noticeable difference ease-in-out duration thresholds 2025 user interface` [arxiv.org, dl.acm.org]
14. `posted blind comparison of two spring animations can you tell which is which motion designers 2026` [x.com, bsky.app]
15. `itch.io browser game pick the smoother easing feel the difference jump A or B blind` [itch.io]
16. `reddit blind test which spring animation feels better drag card SwiftUI` [reddit.com] (**failed**: domain blocked)
17. `Brochu de Freitas Bayesian interactive optimization procedural animation design gallery users choose preferred animation`
18. `sequential line search OR sequential gallery Koyama tune motion transition parameters by human preference demo web`
19. `github preference tuner animation parameters "which do you prefer" bradley-terry elo easing tournament` [github.com]
20. `easing tournament bracket animation pick your favorite curve website copy CSS cubic-bezier winner`
21. `human-in-the-loop optimization of user interface transition animations user preference 2025 2026 paper demo`
22. `Android Studio Animation Preview OR Xcode tool compare two springs A/B toggle on device tweak library blind mode`
23. `"just noticeable difference" spring damping bounce perception study animated UI elements participants overshoot`
24. `how good is your sense of timing animation game adaptive difficulty which box was faster milliseconds web 2026`
25. `"this or that" spring feel picker drag the card choose favorite spring get the code`
26. `github SwiftUI spring tuner A/B compare drag gesture two configs blind shuffle iOS` [github.com]
27. `agent skill "tune by feel" keep A or keep B hidden values animation interface springs live panel 2026`
28. `human duration discrimination moving object animation demo Weber fraction try it yourself two animations which lasted longer staircase online experiment jsPsych`
29. `Show HN spring animation playground blind comparison guess the damping` [news.ycombinator.com]
30. `Framer marketplace plugin compare springs side by side hidden vote transition` [framer.com]
31. `"What's my JND" test just noticeable difference web game duration animation`
32. `DialKit OR tweak panel "A/B" spring presets hold to compare hidden labels motion tuning tool 2026`
33. `website test your motion design eye two identical looking animations one is 50ms slower levels get harder spring bounciness game`
34. `feel test haptic-like touch blind compare scroll physics which friction do you prefer mobile web demo`
35. `"blind" "A/B" spring comparison github pages demo animation "which one is snappier" quiz`
36. `app to feel springs with your finger drag two cards compare spring presets iPhone playground for designers` [apps.apple.com, producthunt.com, github.com]
37. `playtest tool hot-swap two tuning values hidden "which felt better" keep A keep B game dev devlog 2026`
38. `Hapture Android app tune animations by feel spring blind guess preset`
39. `spring feel playground blind game guess which preset, race springs side by side, export SwiftUI Compose CSS`
40. `github Sha547 hapture BlindGuess Compare screen kotlin` [github.com]

## 2. Closest existing things

### Item 1: blind discrimination of UI motion from specs

| Name / URL | What it does | Verification | Platform | How it differs |
|---|---|---|---|---|
| Hapture, Blind tab: https://github.com/Sha547/hapture | Two unnamed springs (A, B), drawn from its presets. You drag and release each, then say which of the two preset names is A. Reveals the answer; keeps current and best streak. | Verified: README, [SpringCompare.kt](https://raw.githubusercontent.com/Sha547/hapture/main/app/src/main/java/com/klynstudios/hapture/core/compare/SpringCompare.kt), [CompareScreen.kt](https://raw.githubusercontent.com/Sha547/hapture/main/app/src/main/java/com/klynstudios/hapture/feature/compare/CompareScreen.kt). Commits run 2026-09-25 to 2026-10-11. README: close to first Play Store release. | Android (iOS "may come later") | Presets only, no pasted or custom specs in Blind mode. Name-the-preset, not ABX. No p-value. No easing curves or durations. Pairs are forced to be at least a minimum distance apart. |
| feel-bench: https://github.com/fangdididi/feel-bench | Agent skill for game feel: blind A/B playtest, exact two-sided sign test, small-sample warning. | Verified (README); 1 commit, 0 stars | Claude Code, Codex, Cursor; Python | Preference, not discrimination. You build the two variants and run the trials yourself. Not UI motion. |
| Video ABX (Even Reel): https://github.com/davidasher1122-creator/even-reel | ABX with p-value on two video files. | Found and verified in the first pass | macOS | Video files, not specs. |

### Item 2: personal threshold (JND) for duration or bounce

| Name / URL | What it does | Verification | Platform | How it differs |
|---|---|---|---|---|
| Perceived-Bounciness: https://github.com/bicheng-xu/Perceived-Bounciness (paper: https://www.bicheng-xu.com/files/Bounce.pdf) | Plays two bouncing-ball animations, asks which looks more physical, and searches for the participant's JND in variation of the coefficient of restitution. | Paper pages 1-2 read; repo file list read; code not read or run | Python research script (2018) | Ball physics, not UI springs. Measures plausibility of random restitution variation, not a difference in bounce or duration. |
| Wang and Bodenheimer transition-duration study: https://eecs.vuse.vanderbilt.edu/People/bobbyb/pubs/sigposter2005.pdf | Adaptive staircase on motion-transition blend length. | Verified in the first pass | Lab study | 3D character motion, no released tool. |
| What's my JND?: https://www.keithcirkel.co.uk/whats-my-jnd/ | About 40 adaptive rounds, reports your personal threshold as one number. | Verified (fetched) | Web | Colour, not motion. Same product shape, so a motion version is an obvious copy to make. |

### Item 3: preference exam that converges and outputs code

| Name / URL | What it does | Verification | Platform | How it differs |
|---|---|---|---|---|
| squishy TUN panel: https://github.com/Xs-and-10s/squishy/pull/20 | Blind "keep A / keep B" while playing. Each round nudges one feel; the winner moves the search, the step grows on a win and shrinks and reverses on a loss. The picks produced 12 merged default values. | Verified (PR description) | One game (Odin) | Same loop as the idea, but for one game's constants. No springs or UI easing, not a reusable product. |
| Brochu, Brochu, de Freitas, animation preference gallery (2010): http://haikufactory.com/files/sca2010.pdf | Bayesian optimisation from user preferences over a gallery of 4 animations. Describes a working application. It says an earlier pairwise, two-at-a-time interface felt inefficient to users. | Verified (pages 1-4 read) | Research app | Smoke simulation with many parameters, not UI curves; gallery of 4, not 1-or-2. No public demo seen. |
| open-mograph timing studies: https://github.com/Chrixtia/open-mograph/pull/20 | Blinded pairs differing in keyframe speed handles; A, B or tie. | Verified in the first pass | Local HTML | No convergence loop or spring code output seen. |
| Sequential line search: https://github.com/yuki-koyama/sequential-line-search | Preferential Bayesian optimisation library. | Search summary; project page fetched (photo and material examples only) | C++/Python | Building block, not applied to motion on the pages seen. |

### Item 4: blind touch mode, drag or fling, spring A or B

| Name / URL | What it does | Verification | Platform | How it differs |
|---|---|---|---|---|
| Hapture, Blind tab: https://github.com/Sha547/hapture | "Drag the dot and let go" on each of two hidden springs, switch with A/B chips, then guess. With haptics. Elsewhere in the app: 14 touch interactions including fling and bottom sheet, spring race and blend, and export to SwiftUI, Compose, CSS, Framer Motion and others (export code unverified by the author's own account). | Verified (source) | Android | Blind mode is a horizontal dot only, presets only, one guess per round, streak but no statistics, no preference vote. |
| squishy A/B: https://github.com/Xs-and-10s/squishy/pull/20 | Flip between hidden A and B tuning while playing. | Verified | One game | Keyboard or button play of a game, no drag or fling stated, no springs. |

Also checked and ruled out as blind tools: DialKit versions (https://github.com/max-sixty/dialkit), Proving Ground for Unity (https://discussions.unity.com/t/released-proving-ground-tune-gameplay-values-live-and-compare-which-settings-played-best/1743755), the Learn UI spring playground (https://learn-ui.com/chapters/motion/springs). The fetched pages showed no blind mode.

## 3. Verdict per item

1. **Blind discrimination from specs: PARTIAL OVERLAP.** Hapture blind-tests spring presets, so "nothing blind-tests springs" is false. I found nothing that takes pasted specs, runs ABX with a p-value, or blind-tests easing curves or durations for UI.
2. **Personal JND for duration or bounce: NO EQUIVALENT FOUND** as a tool for UI motion. The method has lab precedent (rows above), so the method itself is not new.
3. **"Better one or two" preference exam: PARTIAL OVERLAP.** The blind converging A/B loop exists for one game's feel (squishy), and preference optimisation of animation parameters dates to at least 2010. I found nothing that does it for UI springs or easing and emits code.
4. **Blind touch mode: SAME CORE EXPERIENCE EXISTS.** Hapture's Blind tab is drag, release, spring A or B, names hidden. Android only and limited to its presets.

None of this proves absence.

**Biggest threat:** Hapture. It already joins touch, blind comparison and spring code export, is Apache 2.0, and is weeks old and pre-launch, so it may move. ABX, statistics, custom specs and a preference loop would be modest additions to it.

**Venues not searched properly**
- **Reddit:** blocked. Effectively unsearched.
- **Figma Community, Mac App Store, Product Hunt, itch.io, Framer marketplace:** only what the web search index returned; no in-store search.
- **x.com and bsky.app:** index results only; returned little of relevance.
- **GitHub:** web search and specific pages; no code search. Hapture surfaced only on query 36, so similar small repos could be missed.
- **Google Play:** not searched directly, despite being where an Android equivalent would appear.
- **ACM Digital Library:** search results only.
- **YouTube, Discord, non-English sources:** not searched.

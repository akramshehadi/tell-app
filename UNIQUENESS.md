# Uniqueness evidence

The app is **Tell**, a blind test for motion. You paste two animation specs, the app plays A, B and a hidden X, and after twelve rounds it tells you whether you can feel the difference or were guessing.

**Claim.** No equivalent found. That is a statement about what the searches below turned up. It is not proof that nothing exists.

## How the search was run

- 72 ideas were written (`IDEAS.md`). 15 went through a prior-art hunt. Each hunt has its own file in `research/` with every query, every hit and a verdict.
- Each hunt was run by a research agent briefed to prove the idea already exists. I read each report and made the call myself.
- No product was installed or run. Verdicts come from product pages, READMEs, source files and store listings.
- Tell had two hunts. The first used 50 queries and a broad definition (`research/abx-motion.md`). The second used 44 new queries against the narrow product (`research/abx-motion-2.md`).

### Where the searches looked

General web search, GitHub pages and READMEs, Mac App Store listings, Product Hunt, Hacker News, Setapp, itch.io, Figma Community, arXiv and ACM search results, X and Bluesky through the web index.

### Where they could not look properly

- **Reddit.** Blocked for the research tools. Effectively unsearched.
- **Mac App Store, Product Hunt, itch.io, Figma Community, Setapp, Hacker News.** Reached only through the web search index. No in-store search.
- **GitHub.** No code search. The closest hit, Hapture, surfaced on query 36 of the second hunt, so other small repositories could have been missed.
- **Google Play.** Not searched directly.
- **YouTube, Discord and non-English sources.** Not searched.

## Closest existing things to Tell

| Product | What it does | How Tell differs |
|---|---|---|
| [Hapture](https://github.com/Sha547/hapture), Android, pre-launch | A spring playground with code export. Its Blind tab shows two unnamed springs drawn from its presets. You drag and release each, then guess which preset name is A. It keeps a streak. | The closest thing found. It is a guess-the-preset game. It takes no specs of your own, has no hidden X, gives no statistics and covers springs only. Tell answers a different question, which is whether a given person can tell two given motions apart at all. |
| [Even Reel, Video ABX](https://github.com/davidasher1122-creator/even-reel), macOS | ABX between two video files with a binomial p-value. | Compares recorded files. It does not render motion from a spec, and compression and frame timing of the recording sit between you and the motion. |
| [FPS Blind Test](https://fpsblindtest.vxh.pl/en/), [10015.io FPS test](https://10015.io/tools/fps-test), [TechCompare](https://www.techcompare.app/fps-visualizer/fps-difference-test), web | Blind tests of frame rate. | Frame rate only. No easing, spring or duration. |
| [Latency Split Test](https://www.aperturegrille.com/software/), Windows | Blind test of input latency. | Latency only. |
| [Train Your Judgement](https://emilkowal.ski/ui/train-your-judgement), web | Shows two animations and asks which is better. | A taste quiz with a right answer chosen by the author. Not blind discrimination and no statistics. |
| [Bezzzier Game](https://github.com/VladislavDegtyarenko/bezzzier-game), web | Guess the bezier curve from its motion. | A game about naming curves. |
| [What's my JND?](https://www.keithcirkel.co.uk/whats-my-jnd/), web | About 40 adaptive rounds that report your personal threshold as one number. | Colour, not motion. The same shape as Tell's Limit test, which shows the shape works. |
| [Perceived-Bounciness](https://github.com/bicheng-xu/Perceived-Bounciness), research script, 2018 | Finds a participant's threshold for the bounciness of a ball. | Ball physics in a lab script. Not interface motion and not a product. |
| [squishy tuning panel](https://github.com/Xs-and-10s/squishy/pull/20) | Blind "keep A or keep B" loop that tunes one game's feel. | One game's constants. No specs, no verdict. |
| [blind-ab](https://github.com/awarebayes/blind-ab) and audio ABX apps | ABX testing for audio and generic files. | The method Tell borrows. None applies it to interface motion. |

### What the second hunt concluded, item by item

1. **Blind discrimination of motion from typed specs.** Partial overlap, through Hapture. Nothing found takes pasted specs, runs ABX with a p-value, or blind-tests easing curves or durations.
2. **A personal threshold for duration or bounce.** No equivalent found as a tool. The method has lab precedent (Wang and Bodenheimer 2005, Perceived-Bounciness).
3. **A preference exam that converges on a spring.** Partial overlap (squishy, and research going back to 2010). Tell does not build this.
4. **A blind touch mode, drag and release.** Exists in Hapture. Tell does not make this its core.

### Why this still counts as a different core experience

Hapture's promise is "tune a spring by feel and export it", with a guessing game on the side. Tell's promise is "find out whether you can feel the difference between these two". The inputs differ (your own specs, including curves and durations), the task differs (ABX against a hidden X, not naming a preset) and the output differs (a statistical verdict and a measured personal threshold, not a streak). A person who has Hapture still cannot settle the argument Tell settles.

The risk is real and is stated in the README. Hapture is weeks old and could add these features.

## Ideas that were dropped, and what killed them

| Idea | Verdict | Closest existing thing |
|---|---|---|
| Regrow, a cellular automaton that regrows an image | Exists | [nca.wesleymaa.com](https://nca.wesleymaa.com), [superparticles](https://github.com/sher1996/superparticles) |
| Postmark, where every file came from | Exists | [Download Detective](https://apps.apple.com/us/app/download-detective-find-files/id6802291416?mt=12), [FindGlance](https://findglance.com/) |
| Weights microscope | Exists | [llm-microscope](https://github.com/josesimas/llm-microscope), [weights-viz](https://github.com/justinchuby/weights-viz) |
| Sprout, train a tiny language model and watch | Exists | [LabLLM](https://github.com/Greninja9257/LabLLM), [languagemodelbuilder.com](https://languagemodelbuilder.com/) |
| Choir, the system voices sing | Exists | [SingingVoiceStudio](https://github.com/masonasons/SingingVoiceStudio), [Vocalotron Lite](https://apps.apple.com/us/app/vocalotron-lite/id1458469486?mt=12) |
| Draw to find an SF Symbol | Exists | [Glyph Engine](https://www.glyphengine.app/features), [SF Search](https://apps.apple.com/us/app/sf-search/id6738096244) |
| Alignment spellcheck for screenshots | Exists | [PixelCop](https://github.com/0xsmw/pixelcop), [uilint](https://github.com/aselhid/uilint) |
| Motion eyedropper, measure a spring from the screen | Exists | [MotionClone Studio](https://github.com/julianbill06-hub/motionclone), [Dissect](https://apps.apple.com/us/app/dissect-decode-motion/id6762074811) |
| Blacklight, reveal text hidden from people but not from models | Exists | [Aburidashi](https://github.com/Kizuna42/aburidashi), [PhantomLint](https://github.com/tobycmurray/phantom-lint) |
| Ink golf, a daily drawing puzzle scored by a model | Exists | [Nibly](https://nibly.io/about), [Not an Inkling](https://notaninkling.app/) |
| Fine Print, what an app update really changed | Exists | [updiff](https://github.com/intincrab/updiff), [Teardown](https://github.com/AllStreets/teardown) |
| Mondrian, a painting of your window layout through the day | Partial overlap | [IOGraph](https://iographica.com/), [Pane](https://producthunt.com/products/pane-3) |

Two more ideas were dropped before a full hunt finished, and `DECISIONS.md` records why.

## Why Tell beat the others

Three ideas reached a running prototype.

- **Mondrian** ran and produced three or four stacked rectangles from a real day of windows (`proto/mondrian/day.png`). The picture was dull, and nothing about it would bring a person back next week.
- **Motion eyedropper** measured springs from video to within 0.1% (`proto/motion/RESULTS.md`). The idea already exists in at least four tools, so it was dropped. Its measuring code stays as a test instrument.
- **Tell** is the only one of the three whose core was not found, and its prototype is the one that produced a result I did not know in advance. See `DECISIONS.md` for the prototype findings.

Tell also fits the brief's audience most directly. These are people who notice a badly timed animation, and the app asks them to prove it.

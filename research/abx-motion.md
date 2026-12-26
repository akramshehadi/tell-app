# Prior art: blind ABX test for interface animation

Date: 2026-12-26

## 1. Searches run

Web search (the tool is US-only; "site:" means a domain filter was applied):

1. `blind test can you tell the difference between two UI animations` (web)
2. `ABX test for UI animation easing curves spring` (web)
3. `animation duration just noticeable difference test online` (web)
4. `frame rate blind test app 60 vs 120 fps can you tell ABX` (web)
5. `guess the easing curve game` (web)
6. `spring animation comparison blind test designers SwiftUI response dampingFraction` (web)
7. `animation judgement game "which feels better" UI motion quiz designers eye test 2026` (web)
8. `easing quiz game daily guess cubic-bezier animation` (web)
9. `ABX blind test motion perception app macOS` (Mac App Store, site:apps.apple.com)
10. `github blind test animation easing perception ABX frame rate "can you tell the difference"` (site:github.com)
11. `Product Hunt animation eye test game easing timing blind` (site:producthunt.com)
12. `Show HN blind test frame rate latency animation can you tell the difference` (site:news.ycombinator.com)
13. `reddit I made a game test your eye for animation easing timing blind r/web_design r/SwiftUI r/MotionDesign` (site:reddit.com, **failed**: domain blocked to the search tool)
14. `input latency blind test can you feel the difference online tool ms staircase` (web)
15. `itch.io game can you spot the frame rate difference guess fps blind game` (site:itch.io)
16. `Setapp animation comparison tool easing spring designers app` (site:setapp.com)
17. `website which side is 120Hz blind test guess frame rate game score` (web)
18. `"guess the duration" OR "guess the milliseconds" animation game designers ms timing eye test` (web)
19. `game to test your eye for motion design easing spot the difference linear vs ease-out quiz` (web)
20. `hn.algolia easing blind test game Show HN guess the animation curve` (site:news.ycombinator.com, hn.algolia.com)
21. `PsychoPy experiment just noticeable difference animation easing velocity profile discrimination HCI study 2AFC` (web)
22. `latency just noticeable difference touch dragging study Ng "1ms" Deber tapping perception thresholds` (web)
23. `ABX video comparison tool blind test two videos randomized X p-value open source` (web)
24. `"blind test" animation taste game 2026 "which is faster" UI transition 200ms vs 300ms test yourself` (web)
25. `reddit built a tool blind test spring animations see if you can tell the difference iOS developers` (web; returned no Reddit pages)
26. `Mac App Store app animation easing spring compare preview designers cubic-bezier SwiftUI playground` (site:apps.apple.com)
27. `github latency perception JND staircase web app "can you feel" input delay test` (web)
28. `Can't Unsee OR "Method of Action" designer eye test motion animation timing level game` (web)
29. `GitHub refresh rate blind test ABX 60Hz 120Hz macOS app ProMotion guess` (web)
30. `motion taste test game pick the better animation streak score 2026 "animation" designers quiz web app new` (web)
31. `DesignSense game motion timing level; designercize eye test animation easing perception game` (web)
32. `easing curve comparison tool with blind mode side by side guess which is which` (web)
33. `Blur Busters Latency Split Test blind A/B input lag perception tool download` (web)
34. `Deber Jota Forlines Wigdor "How Much Faster is Fast Enough" latency JND direct indirect touch 11 ms dragging 69 ms tapping pdf` (web)
35. `animation duration discrimination threshold Weber fraction UI transitions user study perceived difference milliseconds` (web)
36. `Aperture Grille "Latency Split Test" github readme how many trials lag sensitivity` (web)
37. `SwiftUI Mac app to test your spring animations compare side by side Show HN OR GitHub` (web)
38. `online "can you see the difference" animation A B X identify which animation X is test human perception spring bounce UI 2025` (web)
39. `reddit r/userexperience r/web_design "animation" "blind test" OR "guess which" easing my side project` (web; returned no Reddit pages)
40. `"ABX" video player app blind test compare two video clips identify X frame-accurate interpolation 24fps 48fps tool` (web)
41. `Lakin OR UIST study perception of UI animation duration just noticeable difference transition speed 2025 2026 arXiv` (web)
42. `easings.net cheat sheet and motion.dev spring visualizer compare` (web)

GitHub repository search API (`api.github.com/search/repositories?q=...`):

43. `ABX+animation` (0 hits)
44. `easing+blind+test` (0)
45. `fps+blind+test` (1, unrelated)
46. `refresh+rate+blind+test` (0)
47. `latency+JND` (2, unrelated: image/video compression)
48. `guess+the+easing` (16, the 8 shown were unrelated)
49. `ABX+video` (4; one relevant: even-reel)
50. `animation+perception+staircase` (0)

## 2. Closest existing things

Ordered closest to farthest. "Fetched" means the page was read (through a summarising fetch tool).

| # | Name / URL | What it does | Verification | Platform | How it differs from the idea |
|---|---|---|---|---|---|
| 1 | Video ABX, in Even Reel: https://github.com/davidasher1122-creator/even-reel | Two video files (drag and drop, or two CLI paths). Blind A/B ("which looks smoother") or classic ABX (match X to A or B). Exact binomial p-value and per-trial breakdown at the end. Example uses 8 trials. | Fetched (README) | macOS app, DaVinci Resolve script, CLI; local web playback | Compares video files, not pasted animation specs. Re-encodes to H.264; no stated frame accuracy or dropped-frame voiding; no divergence overlay; no staircase. Built for frame-interpolation checks. |
| 2 | 10015.io FPS test: https://10015.io/tools/fps-test | Two unlabelled windows with the same moving scene, one at double the frame rate; pick the smoother. Pairs get harder; each appears twice on random sides. Frame rates divide the display refresh. | Fetched | Web | Frame rate only. 2AFC, not ABX. No p-value. The blind section says nothing about dropped frames. |
| 3 | TechCompare FPS difference test: https://www.techcompare.app/fps-visualizer/fps-difference-test | 10 rounds, three unlabelled 30/60/120 lanes, "which one is 60?", score out of 10 compared with chance. | Fetched | Web | Frame rate only, fixed stimuli, no p-value. |
| 4 | FPS Blind Test: https://fpsblindtest.vxh.pl/en/ | "Guess FPS" and "Which is smoother?" modes, 30 to 480 FPS, PNG export of results. | Fetched (landing text only; trial and scoring logic unverified) | Web | Frame rate only; no stated statistics. |
| 5 | Latency Split Test (Aperture Grille): https://www.aperturegrille.com/features/ and https://www.aperturegrille.com/software/ | Blind test of your mouse-lag sensitivity at diminishing lag levels (about 20, 10, 5 ms). Search summary adds: 16 trials, two options, pass at 13/16. | Purpose fetched; trial count and pass mark from search summary only | Windows (Unreal Engine) | Input latency only; manual level changes as far as seen; no animation. |
| 6 | ABX input-lag program (TASVideos thread): https://tasvideos.org/Forum/Topics/9064 | Switch between two subjects with different frame delays, pick the laggy one, 20 results, reports a confidence figure. | Fetched | Windows | Latency only; no adaptive staircase stated; old hobby tool. |
| 7 | blind-ab: https://github.com/awarebayes/blind-ab | Local blind A/B of images and videos, shuffled sides, preference votes, Wilson interval, A-vs-A controls. | Fetched | Python, local web | Preference, not discrimination; no ABX. |
| 8 | HN commenter's half-rate blind test: https://news.ycombinator.com/item?id=45781341 | Split screen, one square at full frame rate and one at half; guess, then click to reveal. HTML shared via pastebin (not opened). | Fetched (comment) | Web page | A script, no scoring. |
| 9 | Train Your Judgement: https://emilkowal.ski/ui/train-your-judgement (rebuilt at https://learn-ui.com/chapters/taste/training-judgement) | Two UI animations side by side; pick the better one, write why, read the author's breakdown. The Learn UI version tallies agreement with the author. | Both fetched | Web | Taste training, not discrimination. Not ABX, no statistics. |
| 10 | Bezzzier Game: https://github.com/VladislavDegtyarenko/bezzzier-game | Watch a moving square, shape a cubic-bezier until yours matches; five levels. | Fetched | Web | Reproduction puzzle, not blind discrimination; no statistics. |
| 11 | open-mograph timing studies: https://github.com/Chrixtia/open-mograph/pull/20 | Randomised, blinded pairs differing only in keyframe speed handles; A, B or tie. | Fetched | Local HTML | Preference demo, no statistics, not a product. |
| 12 | Transition-duration JND study (Wang and Bodenheimer, Vanderbilt): https://eecs.vuse.vanderbilt.edu/People/bobbyb/pubs/sigposter2005.pdf | 2AFC with an adaptive staircase (71% correct) on motion-transition blend length. | Fetched (read the PDF) | Lab study, 2005 poster | Same method as the JND mode, applied to 3D character motion. No tool released that I saw. |
| 13 | Audio ABX apps, e.g. https://apps.apple.com/in/app/abx-audiofile-test/id6786673255 and https://github.com/audivane/abx | ABX with a binomial result. | Search summary only | macOS, iOS, web | Same protocol and verdict style; audio only. |
| 14 | Eyeballing Game (Webflow): https://university.webflow.com/interactive-learning/the-eyeballing-game | Design-eye challenges, reportedly including matching easing curves. | **Unverified** (fetch returned 404) | Web | Matching, not blind A/B. |
| 15 | TestUFO: https://testufo.com/ | Side-by-side frame-rate and display motion demos. | Home page fetched; tests not opened | Web | Labelled, no scoring. |
| 16 | Side-by-side easing and spring tools: https://flaviocopes.com/tools/easing-preview/ , https://motion.dev/docs/spring , https://github.com/craftingux/Spring-Visualizer | Preview or tune curves. | Search summaries only | Web, Mac | Labelled; no blind mode mentioned. |
| 17 | Can't Unsee / Method of Action: https://method.ac/ | Designer eye games. Method's five listed games have no motion or timing. Can't Unsee covers static UI, per search summaries. | method.ac fetched; Can't Unsee unverified | Web | No motion. |

## 3. Verdict

**SAME CORE EXPERIENCE EXISTS**, under the brief's definition (blind discrimination of animations, frame rates or latencies with a score or statistic), mainly for frame rate and latency: rows 1 to 6 do this today, and Video ABX does ABX with a binomial p-value on any two clips on macOS.

The narrower product was **not found**: paste SwiftUI or CSS specs, run ABX on easing, spring or duration, get a p-value, then a divergence overlay, with dropped-frame voiding and a JND staircase for designers. I saw nothing that does blind testing from a pasted spec. That is a gap in these searches, not proof of absence.

Venues that could not be searched properly:
- **Reddit**: blocked to the search tool; general searches returned no Reddit threads. Effectively unsearched.
- **Hacker News**: searched through web search with a domain filter, not the Algolia index itself.
- **Mac App Store, Product Hunt, itch.io, Setapp**: only what the web search index returned; no in-store search.
- **GitHub**: repository name/description search plus web search; no code search.
- **Social media, YouTube, Discord, non-English sites**: not searched.
- Some pages refused fetching (ACM, Blur Busters forum, LibHunt, one Nature article), so their contents are unverified.

## 4. Notes: published thresholds

Latency
- Touch JNDs, direct input: 11 ms dragging, 69 ms tapping. Indirect: 55 ms dragging, 96 ms tapping. Improvements as small as 8.3 ms were noticeable across many baselines. 75% threshold, staircases run to 10 reversals. Deber et al., CHI 2015: https://www.tactuallabs.com/papers/howMuchFasterIsFastEnoughCHI15.pdf
- The same paper cites Ng et al. at 6.04 ms for direct dragging.
- Touch-down (land-on) feedback: 20 to 100 ms range, mean JND 64 ms. Jota et al., CHI 2013: https://www.tactuallabs.com/papers/howFastIsFastEnoughCHI13.pdf

Animation duration
- Motion-transition blend length, 12 adults per study, 71% threshold. Start-end transitions: differences of +2 or -3 frames normally distinguished. Center-aligned (10-frame baseline): -7 or +10 frames. The poster text read does not state the frame rate. https://eecs.vuse.vanderbilt.edu/People/bobbyb/pubs/sigposter2005.pdf
- UI animation duration perception thesis, 25 participants (search summary only): https://researchdiscovery.drexel.edu/esploro/outputs/graduate/991014632266904721
- Guidance, not a threshold: most UI animations 100 to 500 ms (search summary only): https://nngroup.com/articles/animation-duration
- Video playback speed JND about 9% when actively discriminating, 18% when noticing afterwards (soccer footage; search summary only, fetch failed): https://www.nature.com/articles/s41598-017-15619-8

Frame rate (anecdotal only; no controlled threshold verified here)
- One HN commenter: 30 vs 60 obvious every time, 72 vs 144 not reliably, including a few other people: https://news.ycombinator.com/item?id=45781341

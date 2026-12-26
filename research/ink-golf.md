# Prior art: "Ink golf against the machine"

Searched 2026-12-26. Nothing was installed or played: "verified" means the page text was fetched and read.

## Searches run

WebSearch (W) or TinyFish search (T).

1. `game draw with the least ink so AI recognizes your drawing` (W, general web)
2. `fool a face detector with a minimal drawing playable demo` (W, general web)
3. `"adversarial doodles" interpretable human-drawn attacks demo game` (W, general web / arXiv)
4. `daily drawing game judged by AI image classifier fewest strokes wins` (W, general web)
5. `drawing game AI judge fewest strokes daily puzzle Show HN` (W, site:news.ycombinator.com)
6. `I made a game where you draw as little as possible until the AI recognizes it` (W, site:reddit.com; **failed**, domain blocked to this tool)
7. `itch.io game draw so the neural network sees it, minimal lines, AI judge drawing` (W, site:itch.io)
8. `Mac drawing game Apple Vision framework judges your doodle` (W, site:apps.apple.com)
9. `github draw minimal strokes fool classifier game VNRecognizeAnimalsRequest OR VNDetectFaceRectanglesRequest drawing` (W, site:github.com)
10. `Product Hunt AI drawing game minimal ink recognize doodle daily challenge 2026` (W, site:producthunt.com)
11. `"least ink" AI guess drawing challenge game` (W, general web)
12. `"fewest strokes" AI recognizes your drawing game "par" golf doodle` (W, general web)
13. `doodle golf AI game draw in as few lines as possible neural net guesses "golf"` (W, general web)
14. `what is the least a face detector will accept as a face drawing experiment pareidolia Apple Vision art project` (W, general web)
15. `draw a QR code by hand that scans game challenge` (W, general web)
16. `game trick the AI: draw something it thinks is a cat but humans don't, scoring by pixels used` (W, general web)
17. `Hacker News draw as little as possible until the model sees a cat minimal drawing classifier confidence meter 2025 2026` (W, general web)
18. `Nibly game least ink wins AI guesses doodles daily` (W, general web)
19. `daily doodle game less ink higher score AI watches as you draw share result wordle-like 2026` (W, general web)
20. `CAPTCHA OCR fooling drawing game write word so computer can read it with minimal strokes` (W, general web)
21. `github.com daily doodle game "ink" score AI guesses canvas CLIP "less ink"` (W, site:github.com)
22. `"Not an Inkling" daily octopus guess your drawing least ink` (W, general web)
23. `Show HN doodle game AI guesses least ink wins` (W, general web)
24. `Mac App Store game draw to fool face detection camera Vision framework drawing "face" game macOS` (W, site:apps.apple.com)
25. `itch.io draw with limited ink AI must recognize it game jam "ink" doodle classifier golf` (W, site:itch.io)
26. `reddit game draw with least ink until AI recognizes it daily` (T, site:reddit.com)
27. `drawing game judged by AI, win with the least ink` (T, general web)
28. `draw minimal face until face detector detects it interactive web experiment` (T, general web)
29. `Not an Inkling drawing game octopus Inky guesses little ink daily puzzle` (T, general web)
30. `Nibly a little ink goes a long way drawing game` (T, general web)
31. `"Apple Vision" framework drawing game macOS "VNClassifyImageRequest" doodle game github` (T, general web / GitHub)
32. `Show HN daily drawing game AI ink budget guess doodle 2026` (T, site:news.ycombinator.com)
33. `Product Hunt draw with least ink AI guesses game` (T, site:producthunt.com)
34. `game where you fool a vision model by drawing, adversarial: AI sees it but humans don't, lowest ink high score` (T, general web)
35. `app store "little ink" OR "least ink" AI guesses doodle daily iPhone Mac 2026 par` (T, site:apps.apple.com)
36. `minimal drawing that Apple Vision face detector or animal recognizer detects, hand-drawn experiment blog` (T, general web)

## Closest existing things

Ordered closest to farthest.

| Name | URL | What it actually does | Platform | How it differs |
|---|---|---|---|---|
| Nibly | https://nibly.io/ and https://nibly.io/about | **Verified.** Daily, same 5 words for everyone. A model guesses live as you draw; the round ends when it gets it. Every line costs ink and the least ink wins (time also counts). Leaderboard, archive, multiplayer. Sketch recogniser trained on Quick, Draw!, running in the browser. | Web | Doodle recogniser, not general photo vision models. 20 s timer. Word targets only. No confidence meter or par mentioned on the page. |
| Not an Inkling | https://notaninkling.app/ (listing: https://listdle.com/games/not-an-inkling/) | **Verified.** Daily, 3 things to draw. An "octopus" guesses each time you lift the pen. Score is the ink left when she gets it (100 each, 300 a day). Shareable result. | Web | Model not named on the page. Guess list rather than a live meter. No face/QR/text detector targets. |
| Scrawl ("Daily Scrawl" mode) | https://alex1xu.itch.io/scrawl | **Verified.** Daily puzzle: draw two words with as little ink as you can, judged by "Squint". Also party modes. | Web (itch.io) | Ink scoring is one part of one mode. |
| Doodle AI: Draw & Guess | https://apps.apple.com/us/app/doodle-ai-draw-guess/id6795617880 and https://play.google.com/store/apps/details?id=com.basel1905.doodleai&hl=en | **Verified.** "Little ink" challenge: get it guessed with as little ink as possible. Also one-stroke mode and a daily word. | iPhone, iPad, Android; store lists Apple-silicon Mac, "not verified for macOS" | Side mode in a party/level game. Model not named. |
| Drawvious | https://play.google.com/store/apps/details?id=net.keyrox.drawvious&hl=en | **Verified.** Daily 5 objects, on-device recogniser guesses live, shareable score. One Stroke and Tiny Canvas modes. | Android | Scores speed, not ink. |
| Predoodle | https://guessdash.com/predoodle | **Unverified** (page only showed "Loading game"). A search summary said "less ink, more points"; it is unclear whether a machine or the player does the guessing. | Web | Possibly humans guess a replayed doodle. |
| Altitoodle | https://altitoodle.io/ | **Verified.** Daily 5 prompts, AI guesses; rarer answers score more; a "One line" badge. | Web | Rewards rarity, not minimal ink. |
| Deviation Game | https://deviationgame.com (Steam: https://store.steampowered.com/app/3104020/Deviation_Game) | **Verified.** Draw so humans understand but an image-recognition AI cannot. | Steam + phones | Fooling in the opposite direction (machine must fail). No ink score. |
| Bad Flamingo | https://github.com/jayelm/bad-flamingo | **Verified.** Draw so a friend guesses it and a CNN does not. | Web, run locally | Same opposite direction. No ink score. |
| Paint.wtf | https://news.ycombinator.com/item?id=25822610 | **Verified.** CLIP scores how well a drawing matches a prompt; leaderboards. | Web | No ink minimisation. |
| izzit | https://producthunt.com/products/izzit | **Verified.** One word a day, 3 tries, a vision model guesses. | iPhone, Android | Scores tries, not ink. |
| Adversarial Doodles (paper) | https://arxiv.org/abs/2311.15994 | **Verified.** Optimised Bezier doodles that people copy by hand to flip ResNet-50. | Research | Not a game (no playable demo found). Doodles overlay a photo; the machine proposes them. |
| AR.PG | https://yayoi-taka.hatenablog.com/entry/2026/05/04/153614 | **Verified.** Camera game using Apple Vision (animals, faces, image classifier) to name "monsters". | iOS, Mac, visionOS | Same frameworks, but no drawing or ink score. |

Also seen, not fetched: Quick, Draw! (https://quickdraw.withgoogle.com/), Invisible Ink (https://invisibleink.cc/), DoodleDuel feedback thread where a commenter suggests scoring by least ink (https://reddit.com/r/DestroyMyGame/comments/1s1nu3l/destroy_my_game_doodleduel_a_levelbased_drawing), DoodleMind, a CLIP daily-challenge repo (https://github.com/Bu0308/DoodleMind).

## Verdict

**SAME CORE EXPERIENCE EXISTS.**

Nibly and Not an Inkling already are daily games where you draw by hand, a model judges as you go, and less ink scores better, with comparable or shareable results. Doodle AI and Daily Scrawl have the same rule as a mode.

**What was not found** (this is the remaining gap, not proof of absence): a game judged by general-purpose or Apple Vision detectors (face, animal, OCR, barcode, photo classifier) instead of a doodle-guessing model; targets such as "a QR code that scans"; a live confidence meter framed as probing a model or making hand-drawn adversarial examples; per-target golf par; a native Mac version of any of this. The difference matters because a sketch recogniser rewards a legible cartoon, whereas a photo-trained model may accept something a person would not read as a cat. Whether Apple's models respond to line drawings at all was not tested, and that is a feasibility question for the idea.

**Venues not searched properly**
- Reddit: the site-filtered WebSearch was blocked; TinyFish returned snippets only and no threads were opened.
- Mac App Store: only web-indexed listings, not the store's own search.
- GitHub: web search only, no code search for Vision API names.
- Product Hunt, Hacker News, itch.io: search-engine coverage only, no on-site search.
- Social video (TikTok, YouTube) and non-English stores were not covered.

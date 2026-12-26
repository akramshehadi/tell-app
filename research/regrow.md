# Prior-art hunt: native macOS "drop in an image, grow a self-healing creature" app

Date of search: 2026-12-26. Method: web search and page fetches only. Nothing was run or tried hands-on.

## Searches run

The venue in brackets is the domain filter or the venue the wording targeted.

1. `train neural cellular automata on your own image in browser, regenerates when damaged` (general web)
2. `growing neural cellular automata playground upload custom image train WebGPU` (general web)
3. `neural cellular automata app Mac App Store train your own creature` (Mac App Store, site: apps.apple.com)
4. `neural cellular automata trainer custom image web app` (GitHub, site: github.com)
5. `Show HN neural cellular automata train in browser your own image` (Hacker News, site: news.ycombinator.com)
6. `I made a site where you can train a neural cellular automaton on any image and damage it` (Reddit, site: reddit.com). **Failed:** the search tool cannot access reddit.com.
7. `Product Hunt neural cellular automata grow your image living creature app` (Product Hunt, site: producthunt.com)
8. `Setapp artificial life app neural cellular automata` (Setapp, site: setapp.com)
9. `app grow image from single seed cell heals itself when you erase it 2025 2026` (general web)
10. `NCA trainer webgpu custom emoji live training demo 2026` (general web)
11. `"neural cellular automata" "upload your own image" train in browser demo regenerate` (general web)
12. `hn.algolia neural cellular automata demo train WebGPU Show HN 2025 2026` (Hacker News, general web)
13. `reddit r/cellular_automata neural cellular automata trained on my own picture heals, web app` (Reddit, general web; returned no Reddit threads)
14. `iOS app neural cellular automata draw creature it learns to regrow` (iOS apps, general web)
15. `huggingface space growing neural cellular automata upload image gradio train` (Hugging Face)
16. `Swift Metal MLX neural cellular automata macOS app growing emoji training on-device GitHub` (GitHub, macOS)
17. `game or artist tool built on neural cellular automata, regenerating creatures, Lenia, Shadertoy, texture NCA interactive demo` (games, Lenia, Shadertoy, texture NCA)
18. `TensorFlow.js neural cellular automata training in the browser drop an image, click to damage` (general web)
19. `"neural cellular automata" WebGPU "drag and drop" OR "drop an image" train live playground site` (general web)
20. `"train your own" neural cellular automata "in your browser" seconds photo regrows 2026` (general web)
21. `Show HN neural CA learns your photo in 20 seconds WebGPU position code` (Hacker News, site: news.ycombinator.com, hn.algolia.com)

**Coverage gap:** Reddit was not effectively searched.

## Closest existing things

"Verified" means the page or source was fetched and summarised. It does not mean the software was run.

| # | Name | URL | What it actually does | Platform | How it differs from the idea |
|---|------|-----|------------------------|----------|------------------------------|
| 1 | **stateful-nca** (Wesley Maa) | https://nca.wesleymaa.com ; https://github.com/WT-MM/stateful-nca | **Verified** (live page, `web/index.html`, README, commits). File picker, drag-and-drop or camera photo; trains on your image in the browser with WebGPU (default 20 s, settable 5 to 600 s); click or drag to damage and watch it regrow; "regeneration" training option; says nothing is uploaded. Model is 126 KB. Commits run 2026-11-29 to 2026-12-24. | Web (WebGPU: recent Chrome, Edge, Safari) | Essentially the whole core loop. No save, export or share code found in the page source. Framed as a research demo for a paper. Uses a positional-code NCA variant with a meta-trained warm start, not the plain Distill model. No collection, not a native app. |
| 2 | **Smart Particles `train.html`** (sher1996/superparticles) | https://github.com/sher1996/superparticles ; https://github.com/sher1996/superparticles/pull/2 | **Verified** (PR and repo page). Pick an image, train in the browser with TensorFlow.js (WebGPU, WebGL or CPU), damage-pool training, loss curve and live training sample, download the result as `.nca.json`. Merged 2026-10-25. | Web, run locally (npm) | Covers live training plus a shareable file. No hosted site found, so a non-expert has to run it from source. Small grids (32x32 or 48x48). 0 stars. Damage interaction on the trained result not confirmed. |
| 3 | **Growing-NCA-WebUI** (semvdn) | https://github.com/semvdn/Growing-NCA-WebUI | **Verified** (repo page). Draw or upload a target, watch training live, "Regenerating" mode, erase tool in a runner. | Local Python server (Flask, TensorFlow); NVIDIA GPU recommended. Hosted WebGL page shows trained models only. | Same feature set, but requires installing Python and running a server. |
| 4 | **self-healing-pixels** (ArpanKumarM) | https://github.com/ArpanKumarM/self-healing-pixels ; https://arpankumarm.github.io/self-healing-pixels/ | **Verified** (repo page). Hosted demo with drag-erase and "Cut in half". Own image only by command-line PyTorch training. | Web demo, Python training | Has the play experience, but custom images need code tooling. |
| 5 | **LivingPixels** | https://github.com/Mneeeeeew/LivingPixels | Unverified (search results only). Draw a 32x32 target, train through a local Python API, damage and watch regrowth. | Local web plus Python | Drawn targets, 32x32, needs a local server. |
| 6 | **Distill "Growing NCA" demo** | https://distill.pub/2020/growing-ca/ | **Verified.** Erase and regrow pretrained patterns; double-click to seed. No image upload described. | Web | Pretrained patterns only. |
| 7 | **High-Res NCA (Cells2Pixels)** | https://news.ycombinator.com/item?id=48567877 | **Verified** (HN thread only). Grow-from-seed with healing, textures, morphing between targets. Own-image training not mentioned. | Web | Pretrained patterns. |
| 8 | **Mycelium** | https://github.com/DhanushKrishna4/Mycelium | Unverified. Browser playback; new PNG targets must be trained locally in Python. | Web plus Python | No in-app training. |
| 9 | **morphopixels** / **smufa/nca** / **menzer-david lizard** | https://github.com/mkobak/morphopixels ; https://github.com/smufa/nca ; https://github.com/menzer-david/neural-cellular-automata | Unverified. PyTorch training, browser playback with damage. | Python plus web | Developer projects. |
| 10 | **ABC Tools NCA sandbox** | https://abc.tools/ml/neural-cellular-automata/ | **Verified.** Click to erase and heal; no target training, no image upload. | Web | Not a trained image. |
| 11 | **Neural-CA Lab** | https://github.com/Dafenxz0/neural-ca-lab | Unverified. Lenia and self-healing CA with presets and a damage tool. | Web (WebGL2) | No custom images. |
| 12 | **LifeGoesOn3DM** and other CA apps on the App Store | https://apps.apple.com/ae/app/lifegoeson3dm/id6746674079?mt=12 | Unverified. Classic cellular automata, no neural training. | Mac / iOS | Unrelated mechanics. No NCA app surfaced on the App Store, Setapp or Product Hunt. |

## Verdict

**SAME CORE EXPERIENCE EXISTS.** nca.wesleymaa.com lets a non-expert supply their own image, trains an NCA on it in the browser without code in about 20 seconds, and lets them damage it and watch it regrow. What was not found is the packaged product around that loop: a native macOS app with a saved collection and sharing (searches can miss things, and Reddit was not covered).

The biggest threat to uniqueness is that this demo is free, needs no install, runs on a Mac in Safari or Chrome, and is very new (published around December 2026). How well it heals was not tested by hand, so it is worth trying with a few hard images, including a cut-in-half test.

Possible room to differ: persistent collection and share files, healing that survives large cuts, the "creature" framing, and native performance for larger or sharper targets.

## Training cost

| Source | Steps | Time | Hardware | Status |
|---|---|---|---|---|
| nca.wesleymaa.com, browser trainer | about 4,700 | about 20 s | M3 Max | Fetched (page claim) |
| stateful-nca PyTorch replication | 4,000 | "a few minutes" | M3 Max | Fetched |
| stateful-nca pretrained examples | 80,000 (offline) | not stated | not stated | Fetched |
| self-healing-pixels | 4,000 | about 25 min per emoji (README command); its Results section says about 60 min with three models in parallel | M3 Pro | Fetched; the two figures differ |
| menzer-david lizard | not checked | about 1 hour per model | M1 MacBook | Search result only |
| morphopixels (regenerating rule) | not checked | about 1 hour | Apple Silicon (MPS) | Search result only |
| Distill article | snapshots up to 4,000 | "a matter of minutes" | current GPU or free Colab | Fetched |

The 20-second figure relies on a warm start meta-trained on about 540 images and a modified architecture. Do not assume a plain Distill implementation will match it: the other consumer-hardware reports range from minutes to about an hour.

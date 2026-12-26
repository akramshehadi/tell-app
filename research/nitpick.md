# Prior-art hunt: "spellcheck for alignment" (screenshot-only near-miss detector)

Research date: 2026-12-26. Nothing here was installed or run. "Verified" means the page was fetched and summarised by the fetch tool; it does not mean the tool was tested.

## 1. Searches run

Venue key: **WS** = Claude web search, **TF** = TinyFish search.

1. `detect misaligned elements in a screenshot automatically tool` (WS, general web)
2. `find inconsistent spacing in UI screenshot off-by-one pixel checker app` (WS, general web)
3. `upload screenshot alignment checker UI near misses measurements 2026` (WS, general web)
4. `github screenshot pixel alignment linter computer vision OpenCV detect 1px misalignment UI` (WS, general web/GitHub)
5. `Mac app spellcheck for design alignment screenshot circles misaligned pixels` (WS, site: apps.apple.com)
6. `Show HN screenshot alignment detector UI spacing off by one pixel` (WS, site: news.ycombinator.com)
7. `Product Hunt AI design QA upload screenshot find alignment and spacing issues` (WS, site: producthunt.com)
8. `reddit tool to check if my UI is aligned from a screenshot automatically` (WS, site: reddit.com; **failed**, domain blocked)
9. `OwlEyes Nighthawk GUI display issues detection from screenshots layout misalignment paper tool` (WS, research)
10. `Figma community plugin spacing checker alignment from screenshot image` (WS, site: figma.com)
11. `Setapp screen measure design alignment app macOS PixelSnap xScope automatic` (WS, site: setapp.com)
12. `screenshot alignment lint CLI for AI agents "near miss" edges gaps from image pixels github` (WS, GitHub/general)
13. `"alignment checker" UI screenshot app` (WS, general web)
14. `reddit r/macapps OR r/UI_Design app that finds misaligned pixels in screenshots` (WS, general web)
15. `"pixel peeper" OR "nitpick" UI screenshot design review app alignment 2026` (WS, general web)
16. `UIS-Hunter OR UIED screenshot design guideline violation alignment detection research tool GUI layout inconsistency from pixels 2025` (WS, research)
17. `screenshot misalignment` (hn.algolia.com API, Show HN; 0 hits)
18. `alignment screenshot pixel UI` (hn.algolia.com API, stories; 0 hits)
19. `AI UI critique upload screenshot detects misalignment inconsistent spacing pixel values annotated` (WS, general web)
20. `github skill script "screenshot" measure alignment gaps pixels off-by-one "optical centering" detector PNG no DOM` (WS, GitHub)
21. `tool to check UI screenshot for misaligned elements and uneven spacing` (TF, reddit.com)
22. `macOS app drop a screenshot, finds misaligned pixels and inconsistent spacing automatically` (TF, general, from 2025)
23. `screenshot alignment linter off by one pixel on-device` (TF, HN + Product Hunt + App Store)
24. `automatic detection of GUI alignment inconsistencies from screenshots pixel-based` (TF, research papers)
25. `misaligned screenshot` (hn.algolia.com API, stories)
26. `github analyze screenshot image detect inconsistent spacing misaligned edges CLI MCP "screenshot" design lint pixels no DOM` (TF, github.com, from 2025)
27. `upload a screenshot, AI finds misalignment 1px and spacing inconsistencies, design QA web app` (TF, general)
28. `Show HN screenshot alignment checker finds near-miss alignment from image` (TF, HN + GitHub + Reddit, 2026)
29. `design lint for screenshots: checks alignment and spacing from an image, Figma plugin or web tool 2026` (TF, Product Hunt + Figma + Chrome Web Store)
30. `Mac app automatically checks alignment in screenshot for designers 2026 new app "alignment" "near misses"` (TF, App Store + Product Hunt + Reddit)
31. `PerfectPixel OR Polypane OR VisBug alignment check screenshot difference "Pixelay" design QA overlay 2026` (WS, general web)
32. `screenshot+misalignment+in:name,description,readme+UI+spacing` (GitHub repository search API; only the first 18 of 282 results read)
33. `"pixel lint" OR "screenshot linter" UI alignment tool` (TF, general)

## 2. Closest existing things

Ordered from closest to farthest.

| Name | URL | What it does | Platform | Difference from the idea |
|---|---|---|---|---|
| ui-council `measure.mjs` (appforgelab/agent-skills) | https://github.com/appforgelab/agent-skills/pull/16 and https://raw.githubusercontent.com/appforgelab/agent-skills/main/ui-council/scripts/measure.mjs | **Verified.** Takes a PNG screenshot (element tree optional). Cuts it into blocks, trims each to its ink, and reports near-miss edges, uneven gaps and padding, rows with no shared guide and almost-centred parts. `--overlay` draws numbered findings with pixel values on a copy. Merged 2026-11-23. | Node 18+ CLI inside an agent skill | By default, edges within 2 units count as aligned and only 2 to 8 are flagged, so 1 px misses are ignored (thresholds are command-line options). No baseline check. No OCR. No GUI; draws bars and guides, not circles. |
| PixelCop (0xsmw/pixelcop) | https://github.com/0xsmw/pixelcop | **Verified.** Detects text and components in a screenshot (Apple Vision, on-device), picks spacing relationships and draws pixel measurements on it; writes overlay, SVG, JSON and report. | macOS 13+ CLI, Swift | Measures but does not judge: no near-miss or inconsistency findings. Same technical stack as the idea. |
| impeccable `measure align` | https://github.com/pbakaus/impeccable/pull/1752 | **Verified.** Reports which element to move, by how much and toward what; near misses 0.5 to 4 px; annotated crops. Merged 2026-12-01; command hidden from help. | CLI over a live page (CDP) | Needs the DOM; no flat images. Same output experience. |
| uilint (aselhid/uilint) | https://github.com/aselhid/uilint | **Verified.** Near-miss alignment, spacing and size findings with measurements, plus overflow and contrast. | CLI, real browser | DOM only. Web pages only. |
| Pixelait Screenshot UI Checker | https://pixelait.com/screenshot-ui-checker | **Verified (marketing page).** AI audit of an uploaded screenshot or URL, including spacing and alignment; findings pinned to locations. | Web | The page shows no pixel measurements and no evidence of 1 px precision. |
| Nighthawk / OwlEye | https://arxiv.org/pdf/2205.13945 , https://github.com/franklinbill/OwlEye | Unverified (search results). Detects and localises display bugs from screenshots: overlap, occlusion, missing images. | Research code | Targets gross rendering bugs, not near-miss alignment. |
| ScreenProof / ProofJudge | https://arxiv.org/abs/2611.10234 | **Verified (abstract).** Boxes UI faults on a screenshot with no reference. 2026-11. | Research, model | Fault families do not name misalignment; no measurements. Tool release not stated. |
| uilint for game UI (Best ROI Media; unrelated to the other uilint) | https://bestroi.media/blog/uilint-screenshot-ui-linter | **Verified.** Screenshot-only linter: cutouts, safe areas, tap targets, contrast, clipping, overlap. | iOS/Android screenshots | No alignment or spacing near-miss checks. |
| UIS-Hunter | https://xin-xia.github.io/publication/icse217.pdf | Unverified. Flags Material Design guideline violations from screenshots or prototypes. | Research, Android | Guideline smells, not pixel alignment. |
| DesignMatch (Figma plugin) | https://figma.com/community/plugin/1659105759055517347/designmatch | Unverified (fetch returned 403). Snippet says it compares a Figma design with a site screenshot to find spacing and alignment problems. | Figma | Needs a design reference. |
| DevLens | https://apps.apple.com/us/app/id6786170387 | **Verified.** Manual measuring on imported screenshots. | App Store | No automatic detection. |
| PixelSnap, xScope, CrossHair | https://setapp.com/apps/pixelsnap , https://apps.apple.com/us/app/xscope-4/id889428659?mt=12 , https://setapp.com/apps/crosshair | Unverified (search results). On-screen rulers and guides. | macOS | Manual. |
| Spacing Checker, My 8px Checker (Figma) | https://www.figma.com/community/plugin/1466797983126548182/spacing-checker-auto-fix , https://www.figma.com/community/plugin/1624710388594420449/my-8px-checker | Unverified. Grid and spacing lint on layers. | Figma | Needs layers. |
| DesignSense | https://apps.apple.com/mo/app/designsense-design-sense/id6785042023?l=en-GB | **Verified.** A quiz game on spotting off-centre and unequal details. | iOS | Not a checker. |

General-purpose LLM chat (drop a screenshot, ask what is misaligned) is a substitute that was not tested. One practitioner post surfaced by search 19 reported coordinate errors of 30 to 40 px on some image sizes, which suggests it is unreliable for 1 px work (unverified).

## 3. Verdict

**SAME CORE EXPERIENCE EXISTS** (as an open-source script, not as a polished product).

ui-council's `measure.mjs` takes a flat PNG with no DOM or design file, finds near-miss edges, uneven gaps and off-centre parts, and draws numbered, measured findings on the screenshot, which meets the "same core experience" definition. What was not found: a native Mac or consumer app doing this, 1 to 2 px sensitivity as the default, text-baseline checks, or anything proven to work well on arbitrary screenshots such as System Settings (the script lists photos, gradients, shadows and low-contrast surfaces as limits).

This is not proof that no closer product exists. Venues not searched properly:

- **Reddit:** blocked for the main web search; covered only by TinyFish snippets, no threads opened.
- **Figma community:** search snippets only; the one fetch attempted was refused (403).
- **Mac App Store and Setapp:** web search only, no in-store search.
- **Product Hunt:** web search only, no on-site search.
- **Hacker News:** the Algolia queries were narrow and mostly empty.
- **GitHub:** repository search read only partially (18 of 282); no code search.

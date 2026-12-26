# Prior-art hunt: "eyedropper for motion" (native macOS app)

Date of search: 2026-12-26. Method: web search and page fetches only. Nothing was installed or run, so "verified" means the project's own page says it, not that it works.

## Verdict first

**SAME CORE EXPERIENCE EXISTS.** Details in section 3.

## 1. Searches run

WebSearch (general web unless noted):

1. `extract easing curve from screen recording tool`
2. `measure animation timing and easing from video, get cubic-bezier`
3. `reverse engineer spring animation parameters from a screen recording`
4. `site:github.com video to spring animation parameters fit damping response from recording` (GitHub)
5. `site:apps.apple.com Mac app measure animation easing from screen recording spring SwiftUI` (Mac App Store)
6. `Product Hunt "motion picker" OR "eyedropper for animation" copy easing from any video` (Product Hunt)
7. `site:news.ycombinator.com easing curve from video spring detector animation` (Hacker News)
8. `reddit SwiftUI how to figure out spring values from video of animation tool` (Reddit)
9. `"Motion Eyedropper" motion.dev alpha screen recording spring easing`
10. `motion.dev Eyedropper tool screen recording animation fit spring Matt Perry` (restricted to motion.dev, x.com, github.com, linkedin.com, bsky.app, threads.com)
11. `video to easing function detector app 2025 OR 2026 "easing" "from video" fit cubic-bezier pixels optical flow`
12. `site:github.com screen recording track element fit cubic-bezier CLI "video" easing detector python opencv` (GitHub)
13. `what easing does this animation use — upload video and get CSS or SwiftUI code Gemini tool`
14. `Setapp OR macOS app "animation inspector" for video, motion spec from screen recording designers developers` (Setapp, macOS)
15. `Figma community plugin extract motion spec easing from video upload` (Figma)
16. `slow motion recording iOS system animation curve reverse engineering sheet presentation spring stiffness 1000 damping 500 mass 3 measured`
17. `"Show HN" video animation measure spring "screen recording" easing curve 2026` (Hacker News)
18. `macapps app that detects spring animation values from screen recording drag over element` (restricted to reddit.com; failed with HTTP 400)
19. `Product Hunt 2026 drop a video of an animation get spring values SwiftUI response dampingFraction app launch` (Product Hunt)
20. `Tracker video analysis OR Kinovea fit damped oscillator UI animation easing measure`
21. `Inspector Spacetime After Effects motion spec easing; Chrome DevTools animations panel; Reveal app animation inspector`

TinyFish search:

22. `"Motion Eyedropper" screen recording animation SAM 2 spring easing curve`
23. `site:reddit.com SwiftUI figure out spring animation values from screen recording app tool` (Reddit)
24. `site:reddit.com iOSProgramming OR macapps OR MotionDesign OR web_design extract easing curve from video recording` (Reddit)
25. `Mac app measure animation from screen recording, drag probe over moving element, spring response dampingFraction, compare with your implementation`
26. `app that analyzes a screen recording and tells you the easing curve and duration of the animation` (apps.apple.com, producthunt.com, setapp.com)
27. `Figma community plugin analyze animation video or GIF to get easing spring values` (figma.com)
28. `blog reverse engineering iOS system animation curve from slow motion screen recording frame by frame spring fit keyboard sheet app switcher`
29. `macOS native app 2026 video to spring animation SwiftUI code on-device measure motion not AI guess`
30. `Motiscope screen recording animation measure easing code`
31. `github SwiftUI macOS app fit spring response dampingFraction from video recording of iPhone animation` (github.com)
32. `CAMediaTimingFunction default control points easeIn easeOut easeInEaseOut values 0.25 0.1 0.25 1.0; UIKit keyboard animation curve 7 spring mass 3 stiffness 1000 damping 500`
33. `kymograph OR slit-scan measure UI animation easing from screen recording draw line across moving element`
34. `animspec best video to code tools for UI animation 2026 extract easing spring`

Hacker News Algolia API:

35. `https://hn.algolia.com/api/v1/search?query=spring%20animation%20screen%20recording&tags=story` (0 hits)
36. `https://hn.algolia.com/api/v1/search?query=easing%20curve%20from%20video&tags=story` (2 irrelevant hits)
37. `https://hn.algolia.com/api/v1/search?query=motion%20eyedropper` (2 irrelevant comments)

## 2. Closest existing things

Ordered from closest to farthest (a judgement call). All rows are verified by fetch unless marked.

| Name | URL | What it does | Platform | How it differs from the idea |
|---|---|---|---|---|
| **Motion Eyedropper** (Motion / motion.dev) | https://x.com/motiondotdev/status/2125968728462393443 ; https://aicrier.com/post/zaneof02xkz7r7tksg9o | Announced 2026-11-26 as work in progress: drop a screen recording, SAM 2 finds animating objects and fits each to a spring or easing curve. The second page calls it alpha and lists bounce, delay, visual duration and cubic-bezier outputs, for web, iOS or screen recordings. | Not stated | Same name idea and same core. Auto detection instead of a probe line. No public release confirmed. No native Mac app, SwiftUI/UIKit export, fit plot or comparison mentioned. https://motion.dev/studio does not mention it. |
| **MotionClone Studio** | https://github.com/julianbill06-hub/motionclone | Drop mp4/mov/webm. Spring constants are fitted numerically (grid search and Levenberg-Marquardt), with R² and RMSE and a visual match score. Outputs Framer Motion, SwiftUI `.interpolatingSpring` and CSS `linear()`. | Local web app (Next.js) | Uses LLM and segmentation models to find layers, and needs a Meta API key. |
| **motionclone** (codename-zen) | https://github.com/codename-zen/motionclone | Reads screen recordings, including from phones. Tracks position, uniform scale, blur and opacity from pixels, fits bezier, spring or steps, and checks your rebuild against the reference, naming what is off (start, duration, easing, overshoot). Regions can be boxed by hand. MIT. | CLI and MCP (Node) | Web-oriented output, no SwiftUI/UIKit stated. No GUI. Small project (3 stars). |
| **framelens** | https://github.com/Makkov-design/framelens | `track` tool follows an element and fits cubic-bezier, spring (stiffness, damping, mass), linear or steps for x, y, scale and opacity, with error and quality grade. Free, MIT. | MCP server; Win, Mac, Linux | No GUI. Built for coding agents. |
| **aitasks `anim` mode** | https://aitasks.io/docs/workflows/screen-recordings/animation | Splits a recording into motion segments, measures progress per frame, fits curves with an RMSE table, outputs Compose, CSS and SwiftUI (spring response and dampingFraction). Has region-of-interest and slow-motion time-scale options. | CLI and agent workflow | No GUI or probe line. |
| **Material Motion Lab** | https://github.com/marmenlind/material-motion-lab | Tracks an image patch, a 1D edge or width/height in a video. Aligns two recordings (A and B). Plots displacement against Material 3 curves, springs or custom references with duration fitting and RMS/max error. All local. | Browser (hosted and self-hosted), optional CLI | **Closest to the probe-and-compare UX.** The page describes comparison with references, not free fitting of new bezier or spring parameters, and no SwiftUI output. |
| **ui-animation skills** (nexu-io open-design; mblode) | https://github.com/nexu-io/open-design/blob/main/skills/ui-animation/SKILL.md ; https://github.com/mblode/agent-skills/blob/main/skills/ui-animation/SKILL.md | Extract frames, track a box, fit springs and beziers (stiffness, damping, zeta, error), emit CSS, Motion, SwiftUI, UIKit or React Native. | Agent skills with scripts | No GUI. |
| **animation-video-to-code** (woodlats) | https://github.com/woodlats/animation-video-to-code | Optical flow fits bezier or spring (with r²); Gemini handles semantics; outputs Framer Motion, Reanimated, CSS. | Web | LLM in the loop; no Apple spring syntax stated. |
| **reverse-edit** | https://github.com/gaznil/reverse-edit | Curve script with region, time range and property options; reports nearest GSAP preset and cubic-bezier, or says it cannot recover one. | Python CLI (OpenCV) | Bezier and presets only; no GUI. |
| **reanimate** and **re-edit** | https://github.com/NiazMorshed2007/reanimate ; https://github.com/zakir5954b-ui/re-edit | Fit easing and springs and report timing error; re-edit adds OpenCV video tracking. | Claude skills | Mostly aimed at live web pages; no GUI. |
| **visual-inspection-mcp** | https://github.com/iscode0/visual-inspection-mcp | `track_motion` follows a region and fits a spring (overshoot, settle time, damping); `motion_image` draws kymographs. | MCP server | Native app windows only on Windows; no code export described. |
| **Motiscope** | https://github.com/KumarSashank/motiscope ; https://producthunt.com/products/motiscope?launch=motiscope | Measures duration, segments and easing shape from local video. Its docs say spring stiffness is only estimated. | Agent plugin (Python, ffmpeg) | No native spring fit, no GUI. |
| **animation-break** | https://github.com/MohamedFuad16/animation-break | Frame timestamps, motion metrics, segments and a motion plan for SwiftUI, CSS, React or AppKit; states what it could not measure. Curve fitting is optional with OpenCV. | Claude Code plugin | Agent workflow, not a measuring GUI. |
| **AnimSpec** | https://animspec.com/ ; https://animspec.com/blog/animation-to-code | Upload a recording, a model writes a motion spec. The site calls values estimates. Paid credits. | Web SaaS | LLM estimate, not measurement. |
| **FrameGrab** | https://producthunt.com/products/framegrab-2 | Free Mac app for frame-accurate trimming; its MCP server lets agents record a window and measure how far and fast an element moves and whether it overshoots. | macOS 14+, Apple silicon | A native Mac app, but no easing or spring fit is described. |
| **Dissect: Decode Motion** | https://apps.apple.com/us/app/dissect-decode-motion/id6762074811 | Frame grids, onion skin, motion trail and a frame-to-frame change graph to judge easing by eye. | iPhone app | No curve fit or parameters. |
| **animation-reverse-engineering** | https://github.com/scriptscrypt/animation-reverse-engineering | Frame dissection; spring and bezier fitting listed as a future extension. | Scripts / skill | No fitting yet. |

Also noted, from AnimSpec's own comparison (https://animspec.com/blog/best-video-to-code-tools, fetched; a competitor's page): **MotionLens** and **Replay** turn recordings into specs or code. Both sites returned hosting errors on 2026-09-26 according to that page; not verified by me.

### Adjacent, not the same thing

- **Curve and spring editors** (you design, they do not measure; not individually verified): https://curveeditor.com/ , https://easinglab.pages.dev/ , https://motion.dev/studio , https://github.com/lennondotw/spring-parameter-tuner , https://prokinetic.app/motion-studio , and cubic-bezier.com.
- **After Effects spec tools** (read keyframes, not pixels; unverified): https://google.github.io/inspectorspacetime
- **Figma plugins** (read Figma data or live pages, not video; unverified): https://www.figma.com/community/plugin/1643260707325473935/motion-spec-exporter , https://figma.com/community/plugin/1677245855050443527/kinetik-motion-design-tokens , https://figma.com/community/plugin/1677553678390950300/capture-motion-by-crafttor-animate-any-website-animation-in-figma
- **Runtime inspectors** (Chrome, Firefox and Safari animation panels, Xcode view debugger, Reveal): need access to the running app. Not researched separately.
- **Physics video trackers** (Tracker, Kinovea): I saw academic damped-oscillator use (https://arxiv.org/pdf/2603.16432) but no UI-animation use.
- **Reverse-engineering write-ups and value collections** (unverified): https://github.com/songoao25/apple-motion , https://raphaelsalaja.com/work/apple , https://codenameone.com/blog/ios27-glass-from-measurements , https://aleahim.com/blog/how-swiftui-animates

## 3. Verdict

**SAME CORE EXPERIENCE EXISTS.** Motion's Eyedropper was announced with the headline concept under nearly the same name, and several working-looking open-source projects already fit bezier and spring values to screen recordings by classical computer vision, some with rebuild-versus-reference comparison and SwiftUI output. I found **no native macOS GUI** combining a hand-drawn probe line, a measured-versus-fitted plot, Apple-syntax export and recording comparison, so what is left is interaction design, packaging and measurement accuracy, not the capability.

This is not proof of absence for that narrower combination. Venues not searched properly:

- **Reddit:** the direct search was blocked; only snippets from a third-party index, no threads read.
- **Setapp:** no catalog browsing; web search only, nothing found.
- **Mac App Store and Figma Community:** search-engine index only, not in-store search.
- **Product Hunt:** search-engine index plus two product pages.
- **X, Discord, Motion's paid channels:** a few posts at most.
- **Runtime inspectors:** not researched.

## 4. Notes: reference values

| Animation | Value | Source |
|---|---|---|
| CSS `ease` | `cubic-bezier(0.25, 0.1, 0.25, 1)` | https://developer.mozilla.org/en-US/docs/Web/CSS/Reference/Values/easing-function |
| CSS `ease-in` / `ease-out` / `ease-in-out` | `(0.42,0,1,1)` / `(0,0,0.58,1)` / `(0.42,0,0.58,1)` | same MDN page |
| CSS `linear` | equals `(0,0,1,1)` | same MDN page |
| SwiftUI `default` (iOS 17+) | response 0.55, dampingFraction 1.0; before iOS 17 it was `easeInOut` | https://gist.github.com/eneko/1fc347ac2c6a055aba6b011791225e70 (Xcode 15.0 interface dump) |
| SwiftUI `spring(response:dampingFraction:)` argument defaults | 0.5, 0.825 | same gist |
| SwiftUI `interactiveSpring` defaults | 0.15, 0.86, blend 0.25 | same gist |
| `.snappy` / `.bouncy` base bounce | 0.15 / 0.3 | https://raw.githubusercontent.com/meta/astryx/main/packages/core/src/motion/uikit/springs.ts |
| `UISpringTimingParameters()` | mass 3, stiffness 1000, damping 500 (behaves as critical, response about 0.344 s) | same springs.ts, measured by its authors on an iOS 26.2 simulator |
| Programmatic sheet present | mass 3, stiffness 1000, damping 500 | same springs.ts |
| Alert / action sheet present | mass 1, stiffness 522.35, damping 45.71 (settles 0.404 s) | same springs.ts |
| Keyboard frame | critically damped, response 0.2667 s; notification reports 0.3833 s, curve 7 | springs.ts and https://raw.githubusercontent.com/meta/astryx/main/packages/core/src/motion/uikit/timing.ts |
| `CAMediaTimingFunction` default | `[0.25, 0.1, 0.25, 1]` | same timing.ts |
| iOS-like drawer (a community convention, not an Apple value) | `cubic-bezier(0.32, 0.72, 0, 1)` | https://github.com/mblode/agent-skills/blob/main/skills/ui-animation/SKILL.md |

Spring conversion: `response = 2π·√(m/k)`, `dampingFraction = c / (2·√(k·m))`.

Apple's own background: https://developer.apple.com/videos/play/wwdc2023/10158/ . The astryx values are a third party's measurements on a simulator, so re-check them before using them as ground truth.

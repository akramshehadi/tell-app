# Prior art: window-geometry "painting of your day" for macOS

Researched 2026-12-26.

## Searches run

"Web" is the general web search tool. "TinyFish" is a second search engine, used mainly to reach Reddit.

1. `generative art from window positions macOS app` (web)
2. `visualize my desktop windows as a Mondrian painting app` (web)
3. `daily artwork generated from your computer usage app "painting of your day"` (web)
4. `window layout art GitHub draw rectangles of open windows over time generative` (web, site: github.com)
5. `Show HN art generated from my window positions / screen time day art` (web, site: news.ycombinator.com, hn.algolia.com)
6. `reddit I made an app that turns my window usage into Mondrian art` (web, site: reddit.com; **failed**, domain blocked for this tool)
7. `Product Hunt app turns your computer activity into generative art Mac 2025 2026` (web, site: producthunt.com)
8. `Mac App Store screen time art app usage turns into artwork daily gallery macOS` (web, site: apps.apple.com)
9. `Setapp app visualize your day of app usage as art` (web, site: setapp.com)
10. `IOGraphica alternative that draws windows instead of mouse path` (web)
11. `window heatmap app records window positions over day visualization macOS CGWindowListCopyWindowInfo art github` (web)
12. `"Mondrian" window tracker desktop art app github mac windows one colour per app` (web)
13. `reddit r/macapps app that makes art from how you use your Mac each day` (web)
14. `quantified self data art from computer usage window activity "portrait of your workday" generative` (web)
15. `ActivityWatch OR RescueTime data generative art visualization of your day poster` (web)
16. `screen activity art app Mac "your day" abstract painting apps you use colors print 2026` (web)
17. `Mondrian app usage visualization macOS menu bar colored rectangles per app timeline art` (web, site: github.com)
18. `Show HN visualize where your windows have been all day heatmap of window placement` (web)
19. `app turns your window positions into Mondrian art` (TinyFish, reddit.com)
20. `mac app generates art from your app usage each day, gallery of your days` (TinyFish, after 2025-01-01)
21. `app "your day as art" Mac tracks apps you use and generates a unique artwork each day poster print` (web)
22. `live wallpaper Mondrian that mirrors your open windows macOS OR Linux OR Windows` (web)
23. `Show HN window geometry art desktop windows painting of your day` (TinyFish, news.ycombinator.com, github.com)
24. `artist software records desktop window outlines over a day composite artwork of working session` (TinyFish)
25. `macOS app records window layout history timelapse replay of your day windows rectangles` (TinyFish)
26. `Mondrian style screen time app each app a colored block daily art` (TinyFish)
27. `I made a mac app that turns my screen time into generative art, each app has its own color` (TinyFish, reddit.com)
28. `computer activity into generative art app, daily fingerprint of your work, export print` (TinyFish, apps.apple.com, producthunt.com, github.com, news.ycombinator.com)
29. `Michael Mandiberg OR artist "window positions" artwork accumulated desktop windows over time generative print` (TinyFish)
30. `GitHub "window positions" art "over time" python script accumulate translucent rectangles of my windows painting` (web)
31. `screen time turned into a painting app, every day a new artwork from how you used your phone or computer` (TinyFish, after 2025-01-01, apps.apple.com, producthunt.com, news.ycombinator.com, reddit.com)
32. `Mac menu bar app paints your workday as abstract art based on which apps you use` (TinyFish, after 2025-01-01)

## Closest existing things

Ordered from closest to farthest. "Verified" means the page was fetched; the description is what that page says, not a test of the software.

| # | Name | URL | What it actually does | Platform | How it differs |
|---|------|-----|-----------------------|----------|----------------|
| 1 | IOGraph / IOGraphica | https://iographica.com/ | Verified. Runs in the background and turns mouse movement into one accumulating abstract image; idle time shows as circles. Saves a square image. | macOS, Windows, Linux (Java) | Same ritual (leave it running, get a picture of your session). Input is the mouse path, not windows. No per-app colour, no live composition, and the page mentions no daily gallery. |
| 2 | window-border | https://github.com/crazyathlete220-stack/window-border | Verified. Menu bar app that outlines each open window in one consistent colour per app, using only position and owning app, with no screen recording permission. | macOS | Same data source and colour rule. A productivity aid: the page describes no history, accumulation, art or export. |
| 3 | Nowhere: habits & screen time | https://apps.apple.com/us/app/nowhere-habits-screen-time/id6753218397 | Verified. Turns your day into a generative artwork with saved days and export. Inputs are sleep, steps, logged moments and "colours" spent to open distracting apps. | iPhone (Mac listed, "not verified for macOS") | Closest "painting of your day with a gallery" framing. Nothing comes from computer windows. |
| 4 | Pane | https://producthunt.com/products/pane-3 (also https://chatgate.ai/post/pane-2) | Verified. Living abstract-art wallpaper driven by sun, weather, calendar, photo colours and, per the second page, optionally battery and CPU. | macOS | Same "your data as abstract art" positioning on the Mac, launched late 2026. Neither page mentions windows or app usage, a daily record or a gallery of days. |
| 5 | Tidest | https://github.com/mixBayes/Tidest | Verified. Open-source window manager with optional local statistics, including normalized window geometry, shown as charts. | macOS 14+ | Records geometry over time, but for analytics. No art. |
| 6 | window-art | https://github.com/willmeyers/window-art (Show HN: https://news.ycombinator.com/item?id=46683858) | Verified. Python library for live-coding visuals made out of new desktop windows. | Not stated on the fetched page | Windows are the paint, not the input. The page does not say it reads existing windows. |
| 7 | Mandiberg, *Quantified Self Portrait* | https://unframed.lacma.org/2017/02/16/michael-mandiberg-workflow | Verified. Art video built from a year of webcam photos and screenshots taken every 15 minutes, plus a sound piece. | Art installation | Computer work turned into art, but from pixels, and not a product. |
| 8 | App-usage images (research) | https://arxiv.org/abs/1912.11721 | Verified. Encodes app usage as simple images to identify users with a neural network. | Mobile study | Usage as images, for biometrics, not art. |
| 9 | RememberMyWindow | https://github.com/PerpetualBeta/RememberMyWindow | Unverified (search result). Tracks window arrangements and restores them. | macOS | Same API, utility purpose. |
| 10 | Chrona | https://github.com/thiagomiranda3/Chrona | Unverified (search result). Menu bar time tracker with timelines and charts. | macOS | Ordinary analytics, no art. |
| 11 | KeyAura | https://apps.apple.com/us/app/keyaura/id6757978127 | Unverified (search result). Keystroke heatmap on the desktop. | macOS | Activity visual from keys, not windows. |
| 12 | Routrait | https://producthunt.com/products/routrait | Unverified (search result). Turns daily walks into a growing painting. | iPhone | Same "passive day becomes a painting" idea in another domain. |
| 13 | Mondriaan Creator | https://www.apphelmond.com/Mondriaan/index.htm | Unverified (search result). Generates random Mondrian-style images. | Windows | The look only; no usage data. |

## Verdict

**PARTIAL OVERLAP**

I found no app that records window geometry and turns it into a Mondrian-style live view, an accumulating daily painting and a gallery. The parts exist separately: passive desktop activity as accumulating art (IOGraph), permission-free per-app window colouring (window-border), and a daily generative canvas with an archive (Nowhere).

Limits: this is a search-based hunt, not proof of absence. Reddit was blocked for the main search tool and only partly covered through the second one, Hacker News was searched through web indexes rather than Algolia's own search, and App Store and Setapp coverage depends on what search engines surface. No software was installed or run.

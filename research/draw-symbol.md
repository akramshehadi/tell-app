# Prior art: "Detexify for SF Symbols" (draw a sketch, get SF Symbols)

Research date: 2026-12-26. Web search and page fetches only. No app was installed or tried, so feature claims below are the vendors' or reporters' own.

## 1. Searches run

| # | Exact query | Venue |
|---|---|---|
| 1 | `draw icon to find SF Symbol` | general web |
| 2 | `Detexify for SF Symbols` | general web |
| 3 | `sketch to search SF Symbols app 2026` | general web |
| 4 | `SF Symbols sketch recognition CoreML classifier github` | general web |
| 5 | `find SF Symbol by drawing it` | site: apps.apple.com (iOS and Mac App Store) |
| 6 | `draw to search SF Symbols` | site: github.com |
| 7 | `SF Symbols draw to search` | site: producthunt.com |
| 8 | `Show HN draw a sketch to find SF Symbols` | site: news.ycombinator.com |
| 9 | `I made an app where you draw to find SF Symbols r/SwiftUI r/iOSProgramming r/macapps` | site: reddit.com (**failed**: domain blocked to the search tool) |
| 10 | `Setapp SF Symbols browser draw search` | site: setapp.com |
| 11 | `SF Symbols license agreement third-party app browse symbols app icon restriction "SF Symbols" App Review rejected symbol browser` | general web |
| 12 | `SF Symbols 8 beta sketch search canvas release notes symbol count` | general web |
| 13 | `draw to search icons app mac sketch find emoji unicode symbols` | general web |
| 14 | `Raycast extension OR Figma plugin search icons by drawing a sketch` | general web |
| 15 | `Shapecatcher draw Unicode character; PopChar sketch search` | general web |
| 16 | `SF Symbols finder draw reddit macapps sketch symbol app launch 2025` | general web |
| 17 | `"sketch to SF Symbol" OR "draw SF Symbol" Core ML blog classifier drawing canvas` | general web |
| 18 | `Iconfinder OR "Noun Project" OR "Material Symbols" OR "Font Awesome" search icons by sketch draw` | general web |
| 19 | `draw to search emoji handwriting Gboard emoji scribble site AutoDraw Quick Draw` | general web |
| 20 | `SF Symbols license "may not use SF Symbols" Xcode and Apple SDKs license agreement mockups Apple-branded operating systems only` | general web |
| 21 | `SymbSearch OR "SForesight" OR "Symbols Finder" app draw sketch SF Symbols Mac` | general web |
| 22 | `DrawGlyph draw to find emoji Unicode SF Symbols` | general web |
| 23 | `github SF Symbols drawing search macOS app sketch canvas match symbols Vision feature print open source` | site: github.com |
| 24 | `SF Symbols 27.3 beta sketch image screen capture search "SF Symbols" December 2026 developer.apple.com release notes` | general web |
| 25 | `Mac app draw a character find emoji and SF Symbols by sketching menu bar App Store` | general web |
| 26 | `reddit SF Symbols "draw" symbol search app I built SwiftUI sketch to find symbol feedback` | general web |

Coverage gap: Reddit could not be searched directly, and no Reddit thread surfaced through general web search.

## 2. Closest existing things (closest first)

| Name | URL | What it actually does | Platform | How it differs from the idea |
|---|---|---|---|---|
| **Glyph Engine** | https://www.glyphengine.app/features and https://apps.apple.com/us/app/glyph-engine/id6770173062 | Verified (vendor pages). Sketch with trackpad or finger; results update as the stroke changes. Matches SF Symbols **and emoji** on device. A global hotkey opens a radial canvas over the focused app; Return pastes. Also searches by name, meaning and reference image, and generates custom SF-style SVGs (that part is cloud-based). | macOS 15+, iPadOS 18+. Free with in-app purchases for SVG generation. v1.0 Jun 14, v1.0.5 Dec 8 (listing omits year; copyright says 2026). | Practically the whole idea, including the emoji extension. No Unicode search mentioned. Local matching is described as optional. |
| **Apple SF Symbols app, 27.3 beta "Visual Search"** | https://9to5mac.com/2026/12/15/you-can-now-doodle-your-way-through-apples-sf-symbols-library/ , https://www.macrumors.com/2026/12/07/sf-symbols-can-find-icons-from-sketches/ , https://www.macitynet.it/sf-symbols-27-3-ricerca-icone-disegno/ | Verified (press; Apple's product page does not describe it yet). Small drawing canvas returns similar symbols. Also accepts a pasted or dropped image, a screenshot, or an on-screen selection with a crosshair; keywords can narrow results. Spotted 6 Dec 2026. | Mac (macitynet reports macOS 15.4+). Free, from Apple's developer site. | First-party and free, same core flow. Not confirmed whether results reorder live per stroke. SF Symbols only. Beta. |
| **SF Search** (Luis Fariña Lázaro) | https://apps.apple.com/us/app/sf-search/id6738096244 and https://news.ycombinator.com/item?id=42260673 | Verified. Draw, get similar SF Symbols, copy the name; also name search and favorites. Create ML image classifier (per the Show HN post, Nov 2024). Updated through v1.6.0 ("for iOS 27"). | Listed as iPhone; also runs on Apple Silicon Macs. Free. | Not a native Mac design (touch first). Live updating not stated. No emoji or Unicode. |
| **SF Symbols Finder** (Dayeon Moon) | https://apps.apple.com/us/app/sf-symbols-finder/id6479301549 | Verified. Drawing canvas returns the closest match; on-device natural-language search; full browser; tap copies the name. Since Mar 2024; 2.x adds SF Symbols 7.2 support per the listing. | iPhone, iPad, Mac (macOS 13+), Vision Pro. Free. | Same core experience. Live updating and on-device drawing recognition not stated. |
| **DrawGlyph** | https://drawglyph.com/ | Partly verified: the page fetch returns little beyond the title "Draw to Search Unicode Characters". One fetch summary claimed live matching and emoji/SF Symbols coverage, a second fetch and a search did not support it, so treat it as **Unicode only**. | Web | Covers the Unicode extension, not SF Symbols (as far as confirmed). |
| **allsvgicons Draw Icon Search** | https://allsvgicons.com/draw-icon/ | Verified. Sketch, ranked open-source SVG icons by match %; refreshes on each pen lift. Geometry matching on a server, no AI. | Web | Same interaction, but no SF Symbols mentioned, not on device. |
| **Shapecatcher** | https://shapecatcher.com/ | Verified. Draw, click "Recognize", get Unicode characters (11,817 glyphs). | Web | Unicode only; button-triggered, not live. |
| **sketch-svg-match** (antfu) | https://github.com/antfu/sketch-svg-match | Verified. Open-source library matching freehand strokes to an SVG icon index; credits SF Symbols as an inspiration. | JavaScript | A building block, not an SF Symbols app. |
| **Detexify** | https://github.com/kirel/detexify | Unverified (search results only). Draw a symbol, get LaTeX commands. | Web, Android port | LaTeX only. |
| **Gboard draw-an-emoji** | https://techcrunch.com/2017/06/12/googles-smart-keyboard-app-gboard-adds-phrase-suggestions-a-draw-an-emoji-feature-more/ | Unverified (search results only). Sketch, emoji suggestions update as you draw. A 2019 teardown reported planned removal. | Android | Emoji only. |
| **FindSFSymbols** | https://github.com/tornikegomareli/FindSFSymbols | Unverified (search result). Plain-language SF Symbol search, on-device. | macOS 14+ | Text, not drawing. |
| **TraySFIconMenu** | https://github.com/kmshiii/TraySFIconMenu | Unverified (search result). Menu bar browser with keyword search and insert into editors. | macOS 26+ | Text, not drawing. |
| **sf-symbols-classifier** | https://github.com/pmarquees/sf-symbols-classifier | Unverified (search result). Maps an English phrase to ranked symbol names, offline. | Swift, JavaScript | Text, not drawing. |
| **Codepoint** | https://appahead.studio/apps/codepoint/ | Verified. Search and organize glyphs, emoji and SF Symbols; no drawing search mentioned. | macOS, iOS, visionOS | No sketching. |

Not found in the searches run: a Raycast, Alfred, Figma or Xcode extension with sketch search; a Setapp SF Symbols sketch browser (PopChar on Setapp was described in one search summary as offering sketch search of characters, unverified, and a later search could not confirm it); sketch search on Font Awesome, Noun Project, Iconfinder or Material Symbols themselves.

## 3. Verdict

**SAME CORE EXPERIENCE EXISTS.**

Glyph Engine already does live, on-device sketch matching of SF Symbols and emoji on the Mac with a trackpad, and Apple's own SF Symbols 27.3 beta has added a drawing canvas. SF Search and SF Symbols Finder have offered draw-to-find since 2024, so the idea is neither new nor unoccupied.

What might still be open (none of it proven absent): adding the wider Unicode set to the same canvas, noticeably better matching accuracy, or an open-source or menu-bar-first take. These are refinements, not a new category.

## 4. Notes

### Symbol count
- 9to5Mac (15 Dec 2026) reports 7,378 symbols. Apple's page says over 7,000: https://developer.apple.com/sf-symbols/
- Current releases seen: SF Symbols 27, with 27.3 in beta.
- TraySFIconMenu's README reports over 8,200 renderable names on macOS 27.3, evidently counted differently (unverified).

### Licensing
- Terms quoted in an Apple developer forum thread (https://developer.apple.com/forums/thread/724523): symbols count as system-provided images under the Xcode and Apple SDKs agreements.
- They must not be used, nor confusingly similar glyphs, "in your app icons, logos, or any other trademark-related use." Apple can require changes or discontinuance. So the app's own icon cannot be an SF Symbol.
- Use is tied to Apple platforms. A web version that ships symbol artwork would be a licensing risk.
- No source found states a specific ban or permission for third-party symbol browser apps, or any App Review rejection of one. Several are listed on the App Store, which suggests they are tolerated (an inference, not a permission).
- The full current license text was not read. Check the agreement bundled with the SF Symbols download before shipping, especially for exporting or copying symbol images.

# Prior art: "Fine Print" (what a Mac app update really changed)

Hunt date: 2026-12-26. Web search and page fetches only. Nothing was installed or run, so "verified" means the tool's own page says so, not that it was tested.

## Searches run

| # | Exact query | Venue |
|---|---|---|
| 1 | `see what changed inside a Mac app update` | General web |
| 2 | `compare two versions of macOS app bundle entitlements frameworks strings diff tool` | General web |
| 3 | `LibChecker for macOS alternative snapshot app changes after update` | General web |
| 4 | `detect when a Mac app update adds new permission or entitlement` | General web |
| 5 | `github diff two .app bundles release notes "Info.plist" entitlements privacy manifest CLI` | GitHub |
| 6 | `Show HN: what did this app update really change mac entitlements SDK diff` | Hacker News |
| 7 | `site:apps.apple.com mac app inspector compare app versions entitlements frameworks changes after update` | Mac App Store |
| 8 | `site:producthunt.com Mac app update changes tracker permissions SDKs "what changed" app bundle` | Product Hunt |
| 9 | `reddit r/macapps app that shows what really changed in an update instead of "bug fixes and performance improvements"` | Reddit (indirect) |
| 10 | `MCP server OR agent skill diff two app versions explain what changed in this update macOS 2026` | Agent skills / MCP |
| 11 | `app update teardown strings diff tool 9to5Mac finds unreleased features automated` | Teardown tools |
| 12 | `Apparency OR "Suspicious Package" OR Archaeology OR AppSight compare two versions of an app bundle diff` | Inspectors |
| 13 | `site:news.ycombinator.com Show HN mac app updates diff entitlements "release notes" what actually changed` | Hacker News |
| 14 | `track entitlement changes installed apps macOS new login item after update monitor` | General web |
| 15 | `Setapp app that shows changes after app update permissions frameworks inspector` | Setapp |
| 16 | `"app diff" mac OR "bundle diff" OR "update teardown" tool localized strings new features hidden in app update` | General web |
| 17 | `reddit MacOS privacy app update added camera microphone permission SDK tracking tool I built diff snapshot every app` (restricted to reddit.com) | Reddit: **failed**, domain blocked |
| 18 | `site:github.com macOS app snapshot after update new SDK trackers permissions localized strings diff menu bar app` | GitHub |
| 19 | `ipsw diff entitlements strings macOS apps between versions blacktop; Emerge Tools OR diffoscope OR "ipa diff" compare app builds` | Build-diff tools |
| 20 | `Updatest OR MacUpdater OR Latest mac updater analyzes app bundle changes permissions AI release notes 2026` | Updaters |
| 21 | `Objective-See OR "What's Your Sign" OR Pearcleaner OR Lasso OR MacSift detect app update changed entitlements compare previous version` | Privacy tools |
| 22 | `Mac app 更新后 权限 变化 对比 应用包 entitlements 版本差异 工具` | Chinese-language web |
| 23 | `"App Anatomy" mac Update Monitor bundle inspector github laszlo farkas` | General web |
| 24 | `SwoopByte Permissions Mac app watches apps for permission changes after updates release` | General web |
| 25 | `tool generates release notes from app binary diff "bug fixes and performance improvements" automatically mac` | General web |

## Closest existing things

Ordered closest first.

| Name | URL | What it does | Platform | How it differs from Fine Print |
|---|---|---|---|---|
| **updiff** | https://github.com/intincrab/updiff | Verified. "See what a macOS app update actually changed". Keeps snapshots; a LaunchAgent re-checks when app folders change and sends notifications. Diffs entitlements (all executables), usage strings, login items, daemons, helpers, system extensions, Sparkle feed and key, hostnames, ATS, frameworks, npm packages, URL schemes, min macOS, size, signing. Compares any two `.app` bundles. Can fetch an older baseline from Homebrew. | macOS CLI (Node 20+), MIT. Repo created 2026-11-07, pushed 2026-12-25, 0 stars | CLI, not a native GUI with drag-and-drop. No general localized-strings diff. README mentions no privacy manifest diff and no SDK naming. |
| **Teardown** | https://github.com/AllStreets/teardown | Verified. Menu-bar app that baselines every installed app and diffs on update: new analytics or session-recording SDKs, new camera, mic or location requests, signing changes, sandbox or hardened runtime disabled, new frameworks, npm packages, web addresses. Template sentences built from measured values. Keeps APFS clones for rollback. Has an MCP server. | macOS 12+ (Apple silicon), build from source, 0 stars | A broader system-inspection suite (network, cleanup, permissions) with update diffing as one part. No signed download. No strings diff or privacy manifest mentioned. |
| **App Anatomy** | https://laszlo-farkas.com/apps/app-anatomy/ | Verified. Free, open-source bundle inspector. Compares two builds (structure, binaries, integrations, signatures, privacy declarations). "Update Monitor" (0.1.4) watches a verified installed app at most hourly while a window is open. CLI and MCP server. | macOS 26+ | Monitoring needs a window open and is per app. It is an inspector first. No strings diff and no written release notes mentioned. |
| **App Trust Preview** | https://apps.apple.com/us/app/app-trust-preview/id6767974737?mt=12 | Verified. Inspects an app, pkg, dmg or zip and compares it with the installed copy: signer, permissions, helpers, sandbox, Hardened Runtime, network access, data collection, Sparkle feed, Electron fuses. Explains changes in plain terms. $1.99, v1.7.1. | macOS 10.13+, Mac App Store | A pre-install trust check. It compares a new download with the installed app, not history after auto-updates. A "Monitor" feature is mentioned but its scope is unclear. No strings or SDK diff mentioned. |
| **duo diff** (part of duo-updater) | https://github.com/jizhi0v0/duo-updater/pull/705 | Verified. Compares two releases (`.app`, `.zip`, `.dmg`, `.pkg`): entitlements, usage strings, URL schemes, launchd, login items, linked libraries, embedded component versions, size, **localization keys** (en, Base, zh-Hans, including renames), Electron modules. Merged 2026-09-17. | macOS CLI | An on-demand developer investigation tool. Reports localization keys, not a consumer summary. No watching shown. |
| **underhood** | https://github.com/harinaralasetty/underhood (diff added in https://github.com/harinaralasetty/underhood/pull/6) | Verified. Offline static analyzer with `diff OLD NEW`: entitlements, launch items, URL schemes, endpoint hosts, signing, nested bundles, ranked by sensitivity. | CLI for macOS and Windows targets | No tracking of installed apps, no SDK or strings diff. |
| **SwoopByte Permissions** | https://swoopbyte.com/blog/mac-app-permissions-change-after-update/ | Vendor's blog fetched; the product is **in development** and unverified. Promises automatic snapshots and a plain-language diff when permissions, Team ID, signature, entitlements or helpers change after an update. | macOS | Permissions and signing only. No frameworks, strings or size mentioned. |
| **EntitlementDiff** | https://github.com/jdotc1/EntitlementDiff | Verified. SwiftUI app plus CLI that diffs main-executable entitlements between two builds. | macOS | Entitlements only. States it has no background scanner. |
| **LibChecker** | https://github.com/LibChecker/LibChecker | Verified (README). Snapshots installed apps and compares changes over time. | Android | The same idea on another platform. No macOS port found. |
| **Suspicious Package** | https://mothersruin.com/software/SuspiciousPackage/use.html | Search snippet only, unverified. "Compare Packages" sends diffable manifests to an external diff tool. | macOS | Installer packages only, raw manifests, no tracking. |
| **ipsw diff** | https://blacktop.github.io/ipsw/docs/cli/ipsw/diff/ | Search snippet only, unverified. Diffs Apple firmware, including entitlements and C strings. Has an agent skill. | CLI | Apple OS images, not installed third-party apps. |
| **AppSighty** | https://apps.apple.com/us/app/appsighty/id6759966383 | Verified. Bundle inspector; its "comparison" is profile entitlements against the binary's. | Mac App Store | No version diff or update watching described. |

Also seen, unverified and farther off: Latest (https://max.codes/latest/) shows developer-supplied release notes; MacUpdater's shutdown was reported by TidBITS (https://tidbits.com/2026/01/09/macupdater-shuts-down-leaving-users-searching-for-alternatives/); SetShot (https://github.com/adamengst/setshot-app) diffs macOS settings, not app bundles; apk-strings-diff (https://github.com/aarnaut/apk-strings-diff) does string diffs for Android.

## Verdict

**SAME CORE EXPERIENCE EXISTS.**

updiff and Teardown both already baseline installed Mac apps, notice updates, and report what changed inside the bundle (permissions, entitlements, login items, frameworks, network hosts), and both can do so without being asked; App Anatomy, App Trust Preview and duo diff cover large parts of the same ground. Every example in the pitch is matched except "214 new phrases, including 'Your trial has ended'": no tool found turns new user-facing strings into readable highlights (duo diff reports localization keys only), and none was seen that reports a newly declared tracking domain from the privacy manifest specifically.

What is still open is product quality and framing, not the concept: a signed native app, update history written as readable release notes, user-facing string highlights and privacy manifest diffs. The leading open-source hits show 0 stars, so adoption appears very low, but they are recent and the space is clearly being built now.

### Limits of this search

- **Reddit** could not be searched: reddit.com is blocked to the search tool, and the indirect query returned no threads.
- **Hacker News** and **Product Hunt** returned nothing relevant; search-engine coverage of them is weak, so this is not evidence of absence.
- **Setapp** and the **Mac App Store** catalogs were only reachable through web search, not their own search.
- Not specifically confirmed: Archaeology, Apparency (search snippets showed no compare feature), Pearcleaner, Lasso, MacSift, Objective-See tools, Updatest, Sparkle, Appcircle, Emerge Tools, diffoscope.
- Absence of a feature above means the fetched page did not mention it, not that the code lacks it.

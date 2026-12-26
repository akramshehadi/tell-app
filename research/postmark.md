# Prior art: browse a Mac by file origin ("Postmark")

Hunt date: 2026-12-26. Web search and page fetches only. Nothing was installed or tested on a Mac.

"Verified" means a page fetch confirmed the claim (vendor's own description, not a hands-on test). "Unverified" means search snippet only.

## Searches run

| # | Exact query | Venue |
|---|---|---|
| 1 | `mac app browse files by the website they were downloaded from` | General web |
| 2 | `kMDItemWhereFroms app macOS browser for download sources` | General web |
| 3 | `group downloads by source domain mac app 2026` | General web |
| 4 | `file provenance mac app see where every file came from AirDrop Mail Messages` | General web |
| 5 | `"where from" metadata files mac app organize by sender source 2025` | reddit.com (FAILED: domain blocked to the search tool) |
| 6 | `Mac App Store downloads manager shows where each file came from source website` | apps.apple.com |
| 7 | `github kMDItemWhereFroms macOS app browse files by origin` | github.com |
| 8 | `Show HN mac app files by where they came from download provenance` | news.ycombinator.com, hn.algolia.com |
| 9 | `Product Hunt mac app remembers where your downloads came from` | producthunt.com |
| 10 | `Setapp downloads organizer files by source website Mac` | setapp.com |
| 11 | `r/macapps app to find files by download source or who sent them` | General web (Reddit) |
| 12 | `Raycast Alfred extension search files by "where from" URL kMDItemWhereFroms` | General web |
| 13 | `"Downloaded From" view Mac file manager AirDrop sender group files by person who sent them` | General web |
| 14 | `Finder smart folder "Where from" AirDrop sender Mail attachment sender search all files from person Mac` | General web |
| 15 | `HoudahSpot "Where from" search files by download source or email sender` | General web |
| 16 | `macOS Tahoe quarantine kMDItemWhereFroms AirDrop sender no longer recorded com.apple.provenance Full Disk Access 2025 2026` | General web |
| 17 | `Hacker News macOS app "where from" metadata downloads by website launch 2026` | General web |
| 18 | `macapps new app 2026 see every file by who sent it or which site, no tagging, Spotlight metadata` | General web |
| 19 | `"where from" browser Mac app GitHub SwiftUI quarantine database download history all files by domain` | General web |
| 20 | `AirDrop received file "Where from" shows sender name Sequoia OR Tahoe Get Info` | General web |
| 21 | `eclecticlight kMDItemWhereFroms Sequoia Tahoe quarantine browsers metadata 2025 2026` | eclecticlight.co |
| 22 | `Hazel rule Source URL/Address sort downloads into folders by website` | General web |
| 23 | `site:apps.apple.com Mac app attachments from everyone browse files by sender Messages Mail` | apps.apple.com |
| 24 | `filegrail files provenance where did this file come from Mac tool` | General web |
| 25 | `macOS mdls kMDItemWhereFroms Mail attachment sender subject message:// AirDrop Chrome Firefox Full Disk Access mdfind results` | General web |
| 26 | `Mail saved attachment "Where from" shows sender name, email subject message: kMDItemWhereFroms array` | General web |
| 27 | `Mac "Where from" smart folder group by website all files Finder Command-F saved search download source tutorial` | General web |
| 28 | `Brello mac app Downloaded From files grouped by site` | General web |
| 29 | `https://hn.algolia.com/api/v1/search?query=%22where%20from%22%20downloaded%20mac%20app&tags=show_hn` (no hits) | Hacker News API |
| 30 | `https://hn.algolia.com/api/v1/search?query=kMDItemWhereFroms` (only old comments, no product of this kind) | Hacker News API |

Reddit was not searched directly (blocked). Treat r/macapps as a gap.

## Closest existing things

Ordered closest to farthest.

| Name | URL | What it does | Platform | How it differs |
|---|---|---|---|---|
| **Download Detective: Find Files** (Arnold Sallay, $4.99) | https://apps.apple.com/us/app/download-detective-find-files/id6802291416?mt=12 and https://radiantbeargames.com/downloaddetective | Verified. Its main purpose is finding files by download source: sidebar of source websites with file counts, All Files and Unknown Source views, search by domain or full URL, open source page. Read-only, no tagging. | macOS 26.5+ | One user-chosen folder at a time ("Version 1 uses one active folder at a time"). Whether Home or the whole disk can be chosen is not stated. No AirDrop, Mail or Messages sender browsing mentioned. |
| **FindGlance** | https://findglance.com/ and https://findglance.com/blog/where-file-downloaded-from-mac | Verified. Finder replacement with a "Downloaded From" view (⇧⌘J) and "Group By Downloaded From": groups by site or app (Gmail, ChatGPT, WhatsApp, Slack, GitHub and others), falling back to the quarantine app name. | macOS 14+, one-time purchase after 7-day trial | A feature inside a file manager. Covers folders allowed in settings. Sources are sites and apps, not people. AirDrop not tested per its guide. |
| **MacEx** | https://macex.app/ | Verified. Finder alternative; "Downloaded From" (⇧⌘J) groups downloads by website; natural search such as "invoice from gmail". $9.99 launch price until 2026-12-31. | macOS | Feature inside a file manager; downloads by website only; no sender browsing mentioned. |
| **Findy** | https://github.com/Shubham-sharma8/findy | Verified (README). Groups downloaded files by 40+ sources, listing Mail and AirDrop among them. 0 stars. | macOS, open source | One section of a search/cleanup app. No per-person browsing described; how AirDrop/Mail are identified is not explained. |
| **GFind** | https://github.com/HridayKadam/gfind | Verified (README). "Downloaded From" view groups by site or app. 0 stars. | macOS, open source | Feature of a file browser; Desktop/Documents/Downloads access; no people. |
| **File Finder** | https://github.com/velusgautam/file-finder | Verified (README). Origin badges, per-domain quick filters, "Downloaded From" overview. | macOS, open source | Feature of a file manager; scope unclear; no people. |
| **Trace** | https://github.com/sharadvc/Trace | Verified (README). Indexes selected folders so files can be found by origin URL, downloading app and rename/move history, including deleted files. MIT, 0 stars. | macOS | Search-first rather than browse-by-source; selected folders; no people. |
| **Brello** | https://brello.ai/guides/find-files-mac/ | Verified (vendor guide, updated 2026-12-23): "Downloaded From" (⇧⌘J) groups every download by site. | macOS 14+ | One feature of a utility app; no people mentioned. |
| **Finder Smart Folder / Spotlight / mdfind** | https://findglance.com/blog/where-file-downloaded-from-mac and https://radiantbeargames.com/downloaddetective/guides/search-files-by-website-mac | Built in. A "Where from contains X" rule or `mdfind` query returns all files from one source, whole Mac included (unverified on current macOS). | macOS | One source per query, and you must already know its name. No list of sources to browse. |
| **FileGrail** | https://github.com/osint-shifu/filegrail | Verified (README). CLI that traces a file's origin from where-froms, quarantine, browser history and more. | macOS/Linux/Windows | Forensic, per file or folder, no grouping by source. |
| **Downloads** (Hubapps) | https://apps.apple.com/ca/app/downloads/id412287306?mt=12 | Verified. Browsable history of past downloads; last update 2022. A snippet mentions "show the original website" (unverified). | macOS 12.3+ | Downloads history, not grouped by origin. |
| **Postfach, Unibox, ChatInbox** | https://apps.apple.com/us/app/postfach-private-mail/id6809901522 , https://apps.apple.com/us/app/unibox/id702816521?mt=12 , https://apps.apple.com/us/app/chatinbox-email-by-sender/id6462772788 | Unverified. Mail clients that list attachments by sender. | macOS / mixed | Cover the "from this person" case for email only, inside a mail client, not files on disk. |
| **jDM, Progressive Downloader** | https://apps.apple.com/us/app/jdm/id1048421894?mt=12 , https://www.macpsd.net/pages/plus/ | Unverified. Download managers with domain or source based sorting. | macOS | Only files they download themselves. |
| **Hazel** (source URL condition) | https://forums.macrumors.com/threads/looking-for-macos-download-manager-that-auto-sorts-files-by-website-file-type.2470504/ | Unverified. A forum commenter cites a Source URL condition for rules that move files. | macOS | Moves files into folders by rule; not a browser. |

Not found: a Setapp app, Product Hunt launch, Show HN, or Raycast/Alfred extension that does this. HoudahSpot's ability to search "Where from" was not confirmed.

## Verdict

**SAME CORE EXPERIENCE EXISTS**, for the website half of the idea. Download Detective is a dedicated app whose main purpose is browsing files by where they came from, with each website as a clickable place and no tagging, and several 2026 file managers ship the same view as a feature.

The qualification matters: no product found browses by **person** (AirDrop sender, Mail sender, Messages sender), and none was confirmed to cover the whole Mac in one view. If the idea is defined by those two things, the finding is partial overlap. This search does not prove nothing else exists (Reddit in particular was not searchable).

## Technical notes

**What writes "Where from"**
- It is `com.apple.metadata:kMDItemWhereFroms`, a binary plist array of strings, written by the downloading app, not derived later by macOS. Browser downloads usually hold the file URL and the referring page. (https://findglance.com/blog/where-file-downloaded-from-mac)
- Not every app writes it. FindGlance's testing found some desktop apps (WhatsApp, Teams, Claude, LocalSend) leave only a quarantine flag, and `curl` downloads have neither. (same page)
- Plain copies and Finder Compress keep it; `cp -X` and command-line `zip` drop it; uploads and email attachments do not carry it onward. (same page)
- It is not proof of origin, since any app can write it. (same page)
- `com.apple.quarantine` is separate: timestamp, app name, event ID, no URL. (same page)

**AirDrop**
- Historically AirDrop writes both a quarantine flag (value starting `0081`) and where-froms containing the sender's long username and machine name. Source is from 2019: https://eclecticlight.co/2019/10/24/airdrop-and-quarantine-flags/
- Unverified warning: forum users report that Sequoia 15.8 and Tahoe 26.x fail to write where-froms on AirDropped videos (page returned 403, snippet only): https://www.dpreview.com/forums/threads/macos-sequoia-15-8-problems.4867284/page-2
- No source confirms current AirDrop sender recording on macOS 26 or 27. **Test this first.**

**Mail**
- Saved attachments have carried sender name and address, subject, and a `message:` ID. The example is from 2017: https://github.com/elastic/beats/issues/5336
- A forum snippet shows separate keys `kMDItemOriginSenderHandle` and `kMDItemOriginSubject` (unverified): https://www.noodlesoft.com/forums/viewtopic.php?f=4&t=15988
- Current behaviour was not confirmed.

**Messages**
- Nothing found showing that Messages attachments record the sender in where-froms. Likely needs a different data source (the Messages database). This is an inference, not a finding.

**Tahoe change**
- A researcher reports that on macOS 26.0.1 where-froms returned null for a download URL that carried an authentication token, apparently a quiet Apple fix. Single source, and the scope of the change is unclear: https://afine.com/how-macos-file-metadata-exposed-authentication-tokens

**Permissions**
- Apps need the user's permission for Desktop, Documents and Downloads (https://findglance.com/ , https://github.com/HridayKadam/gfind). Sandboxed App Store apps such as Download Detective use a folder picker.
- An unverified snippet says `~/Library/Messages/Attachments` needs Full Disk Access. Mail's opened-attachment cache sits under `~/Library/Containers/com.apple.mail/`, which Finder search skips (unverified). A whole-Mac, sender-aware app should expect to ask for Full Disk Access.
- `mdls`/Spotlight can show nothing for unindexed locations even when the extended attribute exists, so reading the attribute directly is safer.

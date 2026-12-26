# Prior-art hunt: a piano roll for the Mac's built-in singing voices

Research date: 2026-12-26. Web search and page fetches only. Nothing was installed or run on a Mac.

"Verified" below means the page was fetched and read. It does not mean the software was tried.

## Searches run

| # | Exact query | Venue |
|---|---|---|
| 1 | `piano roll app make macOS say command voices sing` | general web |
| 2 | `"inpt TUNE" macOS say singing phonemes pitch duration` | general web |
| 3 | `VocalWriter KAE Labs Macintosh singing synthesizer software` | general web |
| 4 | `github MIDI to macOS say TUNE format converter singing` | general web (GitHub intent) |
| 5 | `MacinTalk singing synthesizer app compose melody Zarvox Cellos choir` | general web |
| 6 | `Show HN make your Mac sing say command melody editor` | general web (HN intent) |
| 7 | `Mac App Store app make system voices sing your lyrics piano roll` | site: apps.apple.com |
| 8 | `reddit make mac text to speech voices sing a song app TUNE command` | site: reddit.com (**failed**: domain blocked to the search tool) |
| 9 | `Product Hunt Mac app sing with built-in voices lyrics melody harmony` | site: producthunt.com |
| 10 | `Setapp singing voice synthesizer Mac app lyrics notes` | general web |
| 11 | `singing voice synthesizer songwriting app lyrics melody` | site: setapp.com |
| 12 | `saysynth github abelson say command synthesizer TUNE macOS voices sequencer` | general web |
| 13 | `say command [[inpt TUNE]] no longer works macOS Sonoma OR Sequoia OR Ventura singing broken` | general web |
| 14 | `Apple Developer Forums speech synthesis TUNE input mode embedded commands not working Apple Silicon NSSpeechSynthesizer phoneme pitch` | general web |
| 15 | `hacker news say -v TUNE mode make mac sing "inpt TUNE" melody comment` | site: news.ycombinator.com, hn.algolia.com |
| 16 | `SAM Software Automatic Mouth singing piano roll web editor` | general web |
| 17 | `web app browser speech synthesis voices sing melody piano roll choir Blob Opera alternative` | general web |
| 18 | `"MacinTalk" instrument plugin OR app 2025 2026 sing retro Mac voices notes lyrics release` | general web |
| 19 | `Vocalotron Mac app text to song system voices KAE iOS singing synthesizer AVSpeechSynthesizer` | general web |
| 20 | `"say" command TUNE singing macOS 2024 OR 2025 gist phonemes "P 440" script sings Daisy` | general web |
| 21 | `github "TUNE" say singing MacinTalk voices editor app Swift sing lyrics notes Fred Zarvox 2026` | site: github.com, gist.github.com |
| 22 | `macOS Tahoe say TUNE phoneme singing voices Fred still works 2026` | general web |
| 23 | `reddit "say" command TUNE stopped working Big Sur Monterey Ventura singing voices Apple Silicon` | general web (no Reddit threads returned) |
| 24 | `iOS app make Siri system voices sing notes AVSpeechSynthesizer pitchMultiplier melody composer choir app` | general web |
| 25 | `Panthera Speech MacinTalk singing TUNE Apple speech engine emulation project` | general web |
| 26 | `"TUNE" format speech synthesis "no longer supported" OR "stopped working" macOS MacinTalk sing Catalina Big Sur say` | general web |
| 27 | `macOS "[[inpt PHON]]" OR "embedded speech commands" ignored Sonoma Sequoia say voices Fred 2024 2025` | general web |
| 28 | `VocalWriter used Apple MacinTalk speech engine singing 1998 history KAE Labs Apple voices` | general web |
| 29 | `"speech synthesizer choir" OR "say command choir" Mac voices harmony multiple say processes singing project` | general web |
| 30 | `OpenUtau macOS singing synthesizer piano roll macOS say voicebank Fred MacinTalk UTAU voicebank` | general web |
| 31 | `Product Hunt OR Show HN 2025 2026 retro Mac voices singing app Zarvox piano roll "sing" native macOS` | general web |

Also queried the Hacker News Algolia API for comments containing `"inpt TUNE"` (one hit).

Coverage gap: **Reddit is effectively unsearched.** Treat it as unchecked.

## Closest existing things

Ordered closest first.

| Name | URL | What it does | Platform | Still available | How it differs from the idea |
|---|---|---|---|---|---|
| Singing Voice Studio (masonasons) | https://github.com/masonasons/SingingVoiceStudio | **Verified.** Song editor with notes, lyrics, many tracks and backing tracks. On a Mac it uses the system's own MacinTalk voices: each syllable is spoken from phonemes, then retimed and retuned to the score ([v1.2 notes](https://github.com/masonasons/SingingVoiceStudio/releases/tag/v1.2)). MIT licence. | macOS (Apple Silicon, 11+, signed and notarized), Windows | Yes. v1.0 2026-10-02, v1.10 2026-12-16 ([releases](https://github.com/masonasons/SingingVoiceStudio/releases)). Forks exist, e.g. https://github.com/eigencrow/SingingVoiceStudio | Note list and note editor, no piano roll mentioned. Screen-reader first, C++/wxWidgets. Many engines, the Mac voices being one. Retunes audio instead of using TUNE. |
| Vocalotron / Vocalotron Lite | https://apps.apple.com/us/app/vocalotron-lite/id1458469486?mt=12 (fetched: https://apps.apple.com/cn/app/id1458469486) | **Verified** from the store listing. Turns text into a sung vocal with macOS system voices. Notes table sets pitch, text and timing; chord editor adds background harmony. | macOS 10.13.4+ | Listed on the Mac App Store. Last update 1.20, 2020-04-27. | Table, not a piano roll. Aimed at placeholder vocals for DAWs. Several independent sung voice parts are not mentioned. |
| Deeemtee | https://github.com/orange303-afk/Deeemtee | **Verified.** Piano roll with lyrics per note and MIDI import; speech from macOS `say`/MacinTalk, pitched with a WORLD vocoder or time-stretch engine. Chords can trigger lines polyphonically. The [v0.2.0 notes](https://github.com/orange303-afk/Deeemtee/releases/tag/v0.2.0) say macOS includes the classic voices. | macOS universal and Windows; VST3, AU, standalone | Yes. Repo created 2026-12-09, 1 star. | A DAW instrument plugin first. Multi-voice choir arrangement with a different voice per part is not described. |
| saysynth | https://pypi.org/project/saysynth/ ([author's write-up, 2025-12-20](https://brian.abelson.live/log/2025/12/20/saysynth-composition-codes.html)) | **Verified.** Command-line and YAML sequencer driving `say` with per-phoneme duration and pitch (the TUNE syntax). Chords, arpeggios, multi-track, monophonic MIDI input. | macOS 12.x and below | Package still listed; 1.0.11, 2023-11-25. Does not work on current macOS per its own page. | No GUI, drone-oriented, no piano roll. |
| MacVocalSynth | https://github.com/lemonkat/MacVocalSynth | **Verified.** Python: takes a `.ust` file, has the "Good News" voice speak/sing syllables, then pitch- and time-shifts them with RubberBand. | macOS | Repo up, 7 commits, no date shown. | No editor (suggests OpenUtau to write files). One voice. |
| say-sing | https://github.com/bricehuang/say-sing | **Verified.** Generates `say` commands from a note file, faking pitch with fast repeated syllables. | macOS Terminal, Python 2.7 | Repo up; depends on Python 2.7. | No GUI, no lyrics in the usual sense, F2 to F4 only. |
| VocalWriter (KAE Labs) | https://www.mactech.com/2005/07/18/vocalwriter-2-0-release-supports-mac-os-x-for-vocal-synthesis/amp/ (archive: https://www.macintoshrepository.org/2230-vocalwriter) | **Verified** (MacTech). Music editor that sang English lyrics, 20-voice vocal polyphony in 2.0. Press coverage from 1998 describes KAE's own vocal-tract synthesis; no source found saying it used Apple's voices. A blog claim that it drove Apple's engine surfaced in search but is unverified. | Classic Mac OS, then Mac OS X | Old software; archived downloads. No current sales found. | The historical precedent for "a Mac app that composes singing". Not built on current system voices. |
| klattsch | https://klatts.ch/play/ | **Verified.** Retro formant vocal synth with piano roll, MIDI import, multiple voice parts (Pro, $9.99). | Browser, macOS, Windows, Linux, Android | Yes | Own engine, not Apple's voices. Very close in look and feel. |
| Boimero, Glottal, VoiSona | https://apps.apple.com/us/app/boimero-vocal-synth-studio/id6737790951 , https://apps.apple.com/nz/app/glottal-singing-voice-synth/id6837412432 , https://apps.apple.com/jo/app/voisona/id6478200421 | **Unverified** (search snippets). Piano-roll vocal synths with their own engines. | iOS/macOS | Listed | Own engines, not system voices. |
| Synthesizer V, Vocaloid, OpenUtau | https://en.wikipedia.org/wiki/Synthesizer_V , https://en.wikipedia.org/wiki/Vocaloid , https://openutau.com/ | **Unverified.** Full piano-roll singing synths. | macOS and others | Yes | Same category, downloaded voicebanks. |
| Blob Opera, CHIMERA, MusicXML Singer | https://artsandculture.google.com/experiment/blob-opera/AAHWrq360NcGbw?cp=e30 , https://alphasignal.ai/news/jameson-hodge-s-chimera-simulates-a-full-vocal-tract-inside-your-browser , https://www.producthunt.com/products/musicxml-singer | **Unverified.** Browser singing and choir tools. | Web | Not checked | Own synthesis, not Apple voices. |

## Verdict

**SAME CORE EXPERIENCE EXISTS.**

By the stated test (compose songs sung by the Mac's built-in voices with per-note pitch), Singing Voice Studio qualifies: it is a current, multi-track song editor that sings with the Mac's own voices, and Vocalotron and Deeemtee also qualify in part or whole. What none of the fetched pages showed is the specific package of a native, graphical piano roll built around stacking the Apple voices into a choir, so that presentation may still be open; this is not proof of absence (Reddit was not searched, and nothing was run).

## Does TUNE still work

**Best evidence says no on current macOS.** This was not tested here, and no source found tests macOS 14, 15 and 26 one by one. No Apple statement about its removal was found.

Evidence against:
- Singing Voice Studio's [README](https://github.com/masonasons/SingingVoiceStudio) (release line dated October to December 2026), on the Mac: "Apple's engine there no longer takes the TUNE or PHON input". This is why it retunes spoken audio. It names no macOS version.
- [saysynth on PyPI](https://pypi.org/project/saysynth/) says it works only on macOS 12.x and below (2023).
- [Abelson, 2025-12-20](https://brian.abelson.live/log/2025/12/20/saysynth-composition-codes.html) calls the DSL deprecated and removed from current macOS.

Older evidence that it did work, and with which voices:
- [mattmontag.com comments](https://www.mattmontag.com/personal/mac-os-x-speech-synthesis-markup): worked on 10.12.x; one report of failure on Mavericks; a December 2019 comment says only pre-"new engine" voices work (Bruce, Victoria, Junior, Ralph).
- [Hacker News, 2015](https://news.ycombinator.com/item?id=10143143): a `say` one-liner using `[[inpt TUNE]]`.
- [Hacker News, 2023](https://news.ycombinator.com/item?id=36494481): a commenter calls TUNE a dead end, last supported by engines up to the Alex generation.

Voices that can still be made to sing **without** TUNE (by retuning audio, per [Singing Voice Studio 1.2](https://github.com/masonasons/SingingVoiceStudio/releases/tag/v1.2)):
- Pitch and rhythm: Fred, Junior, Kathy, Princess, Ralph, Zarvox, Trinoids, Boing, Agnes, Bruce, Victoria, Vicki.
- Rhythm only, own pitch: Albert, Bahh, Bubbles, Deranged, Whisper.
- Cannot sing: Bells, Cellos, Pipe Organ, Alex and others. The README adds that Bad News, Good News and Hysterical also play their own tune whatever they are given.

Consequence for the idea: it cannot rest on TUNE, and the marquee novelty singers (Cellos, Good News, Bad News, Pipe Organ, Bells) cannot be given an arbitrary melody by ordinary means. A quick check before any build is to render a short `[[inpt TUNE]]` phrase with Fred on the target macOS and listen for the pitches.

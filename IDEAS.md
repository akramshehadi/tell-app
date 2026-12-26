# IDEAS

Raw ideas, in the order they came. The first ten are the ones anybody would produce, kept only to show what was pushed past. A one-line verdict follows each.

## The obvious ten (discarded on sight)

1. Menu bar assistant that summarizes what is on screen. Every AI startup ships this.
2. Push-to-talk dictation with a local speech model. Dozens exist.
3. Semantic search over local files. Dozens exist, and Spotlight does it in macOS 26.
4. Screenshot organizer with OCR. Exists many times over.
5. Git history visualizer. Exists.
6. Metal music visualizer. A demo, and it exists.
7. Ambient focus sound generator. Exists.
8. Mechanical keyboard sound app. Exists.
9. Local model runner. LM Studio and Ollama own this.
10. Notch utility. Exists many times over.

## Starting from a hidden thing the Mac knows

11. **Postmark.** Every downloaded file carries where it came from (`kMDItemWhereFroms`, the quarantine attribute, AirDrop sender, Mail sender and subject). Browse the whole Mac by origin instead of by folder: everything from github.com, everything AirDropped from one phone. Shortlisted.
12. **Almanac.** Spotlight already knows what you created, changed, downloaded and opened on every day for years. Show a contribution-graph calendar of your life on this Mac and open any day as a contact sheet. Retroactive, no recording. Shortlisted.
13. Document version time-lapse. `NSFileVersion` holds every autosave of Pages, Keynote and TextEdit documents; turn them into a scrubber and a video. Too few people keep work in those apps.
14. App graveyard. Tombstones for apps not opened in a year, from Spotlight's last-used dates. A cleaner with a joke on top.
15. Scripting atlas. Read every app's AppleScript dictionary and show what each app can be told to do. Script Editor does it, badly, for a small audience.
16. Mac's logbook. Sleep, wake, display, power, network and crash events written as a ship's log, to answer "what happened overnight". Too close to a system monitor, which is excluded.
17. Energy receipts. Apple Silicon reports power draw; print a till receipt in joules for any command or prompt. A stat monitor with a costume.
18. Cable and charger inspector. WhatCable shipped this in 2026.

## Starting from a sense the computer ignores

19. Trackpad as a scale. TrackWeight did it.
20. Lid angle as an instrument. LidAngleSensor did it.
21. Slap detection from the accelerometer. Did the rounds in 2026.
22. Haptic images. Feel the edges of a picture through trackpad clicks. Cannot be judged without a hand on a trackpad, and this Mac is driven remotely.
23. Typing rhythm as a flow meter. Needs Input Monitoring to see keys outside its own window.
24. **Mondrian.** The window server gives every window's rectangle and owning app without any permission. Record the geometry of the day and render it as a painting, one per day. Shortlisted.
25. Trackpad as a potter's wheel with pressure. A demo.

## Starting from a feeling

26. **Sprout.** The feeling of watching something learn. Drop in your own writing and a tiny language model trains from scratch on the GPU while a page of its text develops like a Polaroid, from noise to sentences that sound like you. Shortlisted.
27. Awe at scale. **Weights microscope:** open any model file and zoom from the whole network down to a single weight, one pixel per parameter. Shortlisted.
28. Guilt about context switching. A focus cardiogram from app-switch events. Time trackers own this.
29. Suspense. A Dock-level progress feeling for any long command. Notifiers exist.
30. Nostalgia. A System 7 skin. Infinite Mac exists.
31. Calm while agents work. An "air traffic control" radar for coding agents. Crowded by 2026; cmux and Conductor are installed on half the audience's Macs.

## Starting from a physical object

32. **Choir.** The Mac has shipped singing voices since 1984 (Cellos, Good News, Pipe Organ, Zarvox). A piano roll where you type lyrics, draw a melody and the Mac's own voices sing in harmony. Shortlisted.
33. Label maker. A Dymo for Finder tags. Thin.
34. Polaroid screenshots that develop slowly. A gimmick; the developing idea is better spent on Sprout.
35. Player-piano roll punched from git commits. A gimmick.
36. Mixing desk for per-app volume. SoundSource exists.
37. Light table and loupe for folders of images. Photo cullers exist.
38. Flight recorder for a folder. Snapshot every save so you can scrub back through what an agent did while you were away. JetBrains Local History, Dura and the agents' own checkpoints cover most of it, and nothing about it needs a Mac.

## Starting from a strange use of a sensor

39. Speaker and microphone as sonar for presence. Needs the microphone.
40. Wi-Fi signal strength as a motion detector. Needs Location.
41. Keyboard backlight as a Morse notifier. Private API, laptops only.
42. Fan speed as a wind instrument. Needs root.
43. Dock tile arcade. A whole game drawn in the Dock icon. Funny once.

## Starting from AI culture

44. Tokenizer loupe. Web playgrounds cover it.
45. Context window as a suitcase you pack with files. Repo Prompt and repomix exist.
46. Branching "loom" over token alternatives. Loom tools exist and it needs a downloaded model.
47. Reverse dictionary from embeddings of the built-in Dictionary. Any chatbot does this better.
48. Draw-your-own-data neural net playground in Metal. TensorFlow Playground with a twist.
49. Perplexity highlighter. Colour any text by how surprising a small model finds it. Kept as a possible second act for Sprout, not an app of its own.
50. Font map. Lay out every installed font by visual similarity using Vision feature prints. IDEO's Font Map did the core experience on the web.

## Second pass, after rereading the list

51. **Regrow.** Drop in any small image and a colony of cells learns, on the GPU, to grow into it from a single seed. Then tear a hole in it with the cursor and watch it heal. Neural cellular automata, trained locally on your own picture. Shortlisted.
52. Stochastic parrot. A sharper frame for idea 26. "Stochastic parrot" is the standing insult for a language model, and a parrot is a pet that learns to talk from what it hears. Raise your own, on your own words. Folded into 26.
53. Ambient soundtrack generated from what the Mac is doing, so you can hear an agent's build fail from the next room. A stat monitor for the ears, and I cannot listen to the result.
54. Pinball on your real windows, using window geometry as the playfield. A toy, opened once.
55. Powers of Ten for a model file. The right frame for idea 27, folded into it.

## Shortlist

| # | Name | One sentence |
|---|---|---|
| 26 | Sprout | Feed it your own writing and watch a tiny language model, born knowing nothing, learn to talk like you, from noise to sentences, entirely on your Mac. |
| 27 | Weights microscope | Open any model file and zoom from the whole network down to one weight. |
| 11 | Postmark | Browse every file on your Mac by where it came from. |
| 24 | Mondrian | Your windows paint a picture of your day. |
| 32 | Choir | A piano roll for the Mac's built-in voices. |
| 51 | Regrow | Drop in an image, watch cells learn to grow into it, then wound it and watch it heal. |

Outcome of the first research round (details in `research/`): Regrow, Postmark, Weights microscope, Choir and Sprout each have an existing equivalent and were dropped. Mondrian survived with partial overlap. See the third pass below.

Why these six: each rests on something macOS gives away without a permission prompt (GPU training on unified memory, memory-mapped multi-gigabyte files, Spotlight metadata, window geometry, the speech synthesizer), so the core of each can be built and tested with nobody at the keyboard.

Almanac (12) lost its place to Regrow. It needs years of the owner's real file history to show anything, I may not read the owner's personal files during this run, and "timeline of your digital life" is a category people already know from Rewind and Timing. Postmark has the same testing problem and stays only because the idea is stronger; the constraint counts against it at the final choice.

## Third pass, after five of the six shortlisted ideas turned out to exist

The first shortlist leaned on spectacle ("watch a network learn"), and that ground is crowded in 2026. This pass starts from the audience instead. These are people who notice a badly timed animation and a label that sits one pixel off. What instrument do they lack?

56. Draw to find an SF Symbol. Sketch the icon you have in mind and the matching symbols appear. Researched and dropped: Apple added sketch search to its own SF Symbols app in December 2026, and Glyph Engine and SF Search already did it.
57. **Motion eyedropper.** A colour picker samples a colour. This samples an animation. Drop in a screen recording, drag a probe line across the thing that moves, and the app measures the motion from the pixels and hands back its duration and exact easing as code, such as `.spring(response: 0.42, dampingFraction: 0.78)`. Shortlisted.
58. **Alignment spellcheck.** Drop in any screenshot and the app circles everything that is almost but not quite aligned, from pixels alone: left edges that differ by one pixel, a run of gaps that reads 12, 12, 13, 12. Shortlisted.
59. Font eyedropper. Point at text in an image and find which installed font it is. Find my Font has done this since 2009.
60. Squircle inspector. Measure a corner's radius and continuity from a screenshot. One measurement, not an app.
61. Dropped-frame detective. Find stutters and duplicated frames in a screen recording. Folded into 57 as a second reading of the same recording.
62. Per-window stereo. Each app's sound comes from where its window sits on the screen. Needs the system audio capture permission, which nobody is here to grant.
63. Paint with light. A drawing app whose ink is brighter than white on XDR displays. This display has no headroom and a screenshot cannot show the result.
64. Word calculator. `paris - france + japan` on the built-in word embeddings. Web versions are everywhere.
65. Teach-by-dots painting. Dab a few colours and a tiny network fits the canvas live. TensorFlow Playground in colour; an art toy.
66. Video time-cube. Slice a video as a 3D block of time. An art toy, and the kymograph in 57 is the useful version of it.
67. Model shelf. Find the same multi-gigabyte model file stored three times by three tools. A disk cleaner, and it cannot be tested without downloading models.
68. Window snow globe. A fluid that lives inside a window and sloshes when you drag it. A toy opened once.

### Outcome of the second research round

- 57 Motion eyedropper. Dropped. The prototype in `proto/motion/` recovers springs from synthetic clips to within 0.1% (22 clips), but Motion announced a "Motion Eyedropper" on 2026-11-26 and several open-source tools already fit springs to recordings. See `research/motion-eyedropper.md`.
- 58 Alignment spellcheck. Dropped. An open-source script already flags near-miss alignments in a PNG. See `research/nitpick.md`.

## Fourth pass, looking for a core experience nobody ships

69. Blacklight. Drop a document before you hand it to an AI model and see the text that is hidden from your eyes but visible to the model. Dropped. Aburidashi, pif and PhantomLint already do this. See `research/blacklight.md`.
70. Ink golf. Make the Mac's vision models see a cat with the least ink. Dropped. Nibly and Not an Inkling are daily least-ink drawing games judged by a model. See `research/ink-golf.md`.
71. Blind test for motion. Paste two animation specs, take an ABX test, get a statistical verdict on whether you can feel the difference, then see where the two motions diverge. Partial overlap. Blind tests exist for frame rate, latency and video files. None was found for easing, springs or duration from a pasted spec. See `research/abx-motion.md`.
72. Fine Print. Every update says "Bug fixes and performance improvements". Keep a fingerprint of each installed app and, when it updates, write the release notes the developer did not (new permissions, new SDKs, new phrases, new login items). Dropped. updiff and Teardown already baseline installed apps and report what an update changed. See `research/fine-print.md`.

## Outcome of the fourth research round

- 72, Fine Print: dropped, exists (updiff, Teardown).
- 71, blind test for motion: **chosen**. Working name Tell. See `UNIQUENESS.md` and D10.

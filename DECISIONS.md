# DECISIONS

Choices made without the owner present, newest last.

## D1. "Subsession for each phase" means subagents with fresh context

The brief asks for a subsession per phase and also says never to end the turn. Separate app sessions report back only after this session stops and waits, and they would need their own permission grants with nobody there to give them. Each phase therefore runs its heavy work in subagents that start with fresh context and report back into this session. The main session keeps the judgment calls (idea, design direction, acceptance) and verifies every result itself.

## D2. No dependency on Apple Intelligence

The on-device language model reports "Apple Intelligence is not enabled" on this Mac, and enabling it is a system setting the brief forbids touching. Any idea whose core needs FoundationModels could not be tested here, so the core must rest on frameworks that work today (Vision, NaturalLanguage, SoundAnalysis, Core ML, Accelerate, Metal).

## D3. Core experience must not need a permission prompt

Nobody can click Allow. Ideas whose core needs camera, microphone, screen recording, Accessibility or Full Disk Access cannot be tested end to end, so they lose to ideas that work on user-chosen files, the app's own windows, or unprivileged system signals.

## D4. Five of the first six shortlisted ideas were dropped on evidence

Each research report is in `research/`. The rule from the brief was applied as written: when something offers the same core experience, the idea goes, and better styling does not rescue it.

| Idea | Verdict | What already does it |
|---|---|---|
| Regrow | dropped | nca.wesleymaa.com trains a neural cellular automaton on your own image in the browser and lets you damage it |
| Postmark | dropped | Download Detective, FindGlance and MacEx browse files by the site they came from |
| Weights microscope | dropped | LLM Microscope shows model files one pixel per weight |
| Choir | dropped | Singing Voice Studio and Vocalotron sing with the Mac's voices. My own probe also showed that `say` no longer honours TUNE input on macOS 26 |
| Sprout | dropped | LabLLM and Language Model Builder train a from-scratch model on your own text on a Mac with live samples |
| Mondrian | survives, weak | IOGraph is the same genre for the mouse. Nothing found for window geometry |

Sprout was my favourite, and the pet framing with a scrubbable life was not found anywhere. That is packaging over an existing core experience, so it does not count. I stopped its training prototype unfinished.

## D5. No downloads and no third-party packages

Nobody is here to approve a download, so the app uses only what ships with macOS and Xcode. This also removed any idea that needs a downloaded model.

## D6. The second round of ideas starts from the audience, not from spectacle

"Watch a network learn" demos are plentiful. The brief describes people who notice a badly timed animation, so the third pass in `IDEAS.md` looks for instruments those people lack. Draw-to-find SF Symbols was researched first and dropped (Apple shipped it in December 2026). Motion eyedropper and Alignment spellcheck are in research.

## D7. Five more candidates dropped, one judged weak (2026-12-26)

| Idea | Outcome | Evidence |
|---|---|---|
| Motion eyedropper | Dropped. Same core experience exists. | Motion's own "Motion Eyedropper" announcement and open-source spring fitters, `research/motion-eyedropper.md` |
| Alignment spellcheck | Dropped. Exists as an open-source script. | `research/nitpick.md` |
| Blacklight for documents | Dropped. Aburidashi has the same promise and metaphor. | `research/blacklight.md` |
| Ink golf | Dropped. Nibly runs the same daily least-ink loop. | `research/ink-golf.md` |
| Mondrian | Kept as a fallback only. The prototype painted 18 windows from 8 apps as three or four stacked rectangles, because most windows on this display are maximised. It is also close to the wallpaper genre the brief excludes. | `proto/mondrian/day-small.png` |

The motion measurement prototype works (22 synthetic clips, worst spring error 0.19% outside low-contrast fades). The idea is still dropped, because accuracy is execution and the brief asks for an unfound core experience. The measurement code stays in `proto/motion/` as a possible test instrument for any app that renders animation.

## D8. What the dropped ideas have in common

Twelve of thirteen researched ideas already exist. Each could be built as a web page or a command-line script in a weekend, and in 2026 agents have built most of those. The fourth pass therefore looks for experiences that need something a script cannot give: frame-accurate native rendering, or a record that builds up on one Mac over time.

## D9. Fine Print dropped, the blind test for motion goes forward (2026-12-26)

Fine Print (what an app update really changed) exists as updiff and Teardown, both found in `research/fine-print.md`. That makes 13 of 15 researched ideas taken.

The blind test for motion is the one idea whose core was not found. Blind tests exist for frame rate, input latency and recorded video files. No tool was found that blind-tests easing, spring parameters or duration from a typed spec. It also fits the audience in the brief more directly than any other idea: people who notice a badly timed animation. A second, narrower prior-art hunt is running (`research/abx-motion-2.md`) and a prototype is being built in `proto/abx/`.

Mondrian stays as the second prototyped survivor for the comparison the brief asks for.

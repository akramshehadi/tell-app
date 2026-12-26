# Issues

Every problem found while testing Tell, with its state. Newest round last. An issue is closed only after the fix was seen working in the running app.

| # | Round | Found | Issue | State |
|---|-------|-------|-------|-------|
| 1 | build | self-test on the 160 Hz display | The first two plays right after launch had late frames (gaps of 20 ms and 69 ms against a 6.25 ms frame) and were voided. Voiding is correct, but a first play that never counts would feel broken. | improved, watched. The stage now waits 0.5 s after it attaches before a play is logged. Rerun: 2 of 14 plays dropped one frame (gaps 18.8 and 16.7 ms), were discarded and replayed. In a hand-driven 12-round test no play was discarded. Rate to be measured over a larger sample in round 1. |
| 2 | build | driving the real app through accessibility | No `PlacedButton` (Begin, Play, answers, result actions) responded to an accessibility press. `.accessibilityElement(children: .ignore)` replaced the Button and dropped its press action, so VoiceOver could not activate them either. | fixed, retested: `.accessibilityAction` restored in `Controls.swift`; Begin, Play A/B/X, both answers and Copy result all work by accessibility press in the running app. |
| 3 | build | second launch | On a launch that is not the first, the Bench starts with both fields empty and shows "I could not read that as an animation." under each. The "Try ..." suggestion overflows its column and runs over the other column and the big B. An empty field is not an error. | open (layer 3 brief) |
| 4 | build | reveal on the result screen | Under the exposure plate there is a TIME, MS axis with ticks at 0, 36, 73 ... but the plate's horizontal axis is position. The ticks do not line up with anything and the numbers are not round. | open (layer 3 brief) |
| 5 | build | snapshots at 860x580 | Long specs are cut off mid-word in the Bench fields with no ellipsis, and the bracket label on the small result runs across the END rule. | open (layer 3 brief) |
| 6 | build | Dock | The Dock showed the generic app icon for the build in `dd/`, which was first launched before the icon existed. A copy at a fresh path shows the real icon, so this is a stale system icon cache and not a defect in the bundle. | closed, seen: `scratch/dock2z.png` showed the T icon in the Dock. |
| 7 | build | menu bar | The menu bar is still the default set (Tell, Edit, View, Window, Help). File and Test menus and the shortcuts in `docs/APP_SPEC.md` are missing. | open (layer 3) |

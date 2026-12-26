# Needs a human

Things that could not be checked on an unattended run. Nothing here blocks using the app.

1. **Whether the motions feel different to a person.** The test is about human perception. The engine was checked by frame logs and screen recordings, not by eyes. Run one test with `50 ms apart` and one with `Can anyone tell? (10 ms)` and see that the verdicts feel fair.
2. **ProMotion.** The built-in display (24 to 120 Hz, variable) was not the test display. All live runs were on an external display fixed at 160 Hz. Check that the stage label shows the right rate on the built-in display and that plays are not voided there.
3. **Sound.** The tick and the verdict tone are generated in code and the audio engine reported running, but nobody heard them. Check level and character.
4. **VoiceOver by ear.** Labels, values and order were checked through the accessibility tree, not by listening.
5. **Pressing Save in the Save Card panel.** The panel was seen in the running app with the right file name and folder, and the PNG writer is exercised by the self-test. The automation tool would not press Save in that panel. Save one card and open it.
6. **The full screen key.** View > Enter Full Screen works and was seen. Its shortcut is the system one, Globe-F on this macOS, and my tools cannot press the Globe key. ⌃⌘F sent as a synthetic chord did nothing in three tries. Press Globe-F once and once more to leave.

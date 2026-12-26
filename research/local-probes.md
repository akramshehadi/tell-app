# Local probes

Checks run on this Mac (macOS 26.7.2) while the web research ran.

## Choir: does sung pitch input still work?

Command, run outside the sandbox, output to a file so nothing played aloud:

    say -v Fred -o tune.aiff "[[inpt TUNE]] ~ h {D 80; P 220:0 220:100} AX {D 400; ...} l {D 80; ...} OW {D 600; ...} [[inpt TEXT]]"

The four phonemes add up to 1.16 s of singing. The file came out 24.5 s long with Fred and 43.9 s with Cellos, against 0.89 s for a plain "hello world". The synthesizer is reading the markup aloud as text. TUNE input is not honoured by `say` on this macOS.

Result: the simple path to Choir is closed. What remains is building a pitch-shifting vocoder on top of rendered speech, which is a different and much weaker product.

## Mondrian: is window geometry readable with no permission?

`CGWindowListCopyWindowInfo` returned 16 on-screen windows, all 16 with bounds and owner. Geometry is available. Titles also came back here only because the host terminal already holds Screen Recording; the idea does not use them.

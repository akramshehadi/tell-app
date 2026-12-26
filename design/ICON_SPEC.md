# App icon candidates for Tell

Read decision D11 at the end of `DECISIONS.md` and look at `design/exam/out/sheet.png` for the identity: paper white #FBFAF7, ink #111111, one vermilion #E03A1E, Helvetica Neue Bold, flat print. Tell is a blind test for interface motion: you watch motion A, motion B and an unlabelled X, and say which one X was. The result shows the two motions as multiple exposures with a bracket at the largest gap.

Work in `design/icon/`. Write a swiftc-built CLI (CoreGraphics or SwiftUI ImageRenderer) that renders each candidate at 1024 x 1024 px. Build with `swiftc -O -module-cache-path "$TMPDIR/mc" -o bin/icon *.swift`. `sips` and `iconutil` need the sandbox disabled.

macOS icon shape: a rounded square ("squircle", continuous corners) of 824 x 824 px centred in the 1024 canvas, corner radius about 185 px, with a soft drop shadow (y offset 10, blur 20, black 30%) outside it. Transparent outside. The artwork inside may have very subtle depth (a faint top-to-bottom tone shift of a few percent, a 1 px inner edge) so it sits well in the Dock, but stays flat print in spirit. No gloss, no gradients as decoration.

Candidates:
1. `plate`: paper ground. Two rows of ink squares as multiple exposures, upper row and lower row, the same motion at slightly different speeds so the rows are offset in the middle and coincide at both ends, opacity building left to right, the last squares solid. One vermilion bracket joins the pair of exposures that are furthest apart. Bold, few elements: about 6 exposures per row so it reads at 32 px.
2. `x`: paper ground. A giant vermilion Helvetica Neue Bold `X` filling the square, with small ink `A` and `B` set like an eye chart line above or beside it.
3. `stop`: ink ground. A giant paper-coloured Helvetica Neue Bold lowercase or capital `T` followed by a vermilion full stop, set tight, optically centred.
4. One more of your own that you believe beats these three.

Output: `out/<name>-1024.png` for each, and `out/sheet.png`: every candidate shown at 256, 128, 64 and 32 px on a light strip (#E8E8E8) and on a dark strip (#2A2A2A), labelled. Look at the sheet yourself, fix what reads badly at 32 and 64 px, and reply in under 120 words saying which you would ship and why.

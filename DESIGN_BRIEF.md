# Design brief: Tell

Tell is a blind test for motion. You give it two animations, it shows you an unlabelled one, and you say which it was. After twelve rounds it tells you whether you can feel the difference or whether you were guessing.

## Who it is for

People who argue about springs. A designer says 0.30 s feels snappier than 0.35 s. An engineer says nobody can tell. Today that argument ends when someone gets tired. Tell ends it with a number.

## The feeling

An eye exam crossed with a listening room. Quiet, exact and a little ceremonial. The app never cheers, never scores you with stars and never hurries you. The rigour is what makes the result worth showing to someone.

## The signature moment

The reveal. After the last answer the stage clears. Both motions replay together and leave a trail of exposures behind them, the way Étienne-Jules Marey photographed a bird in flight on one plate. The verdict sets in large type: "You can tell.", "Too close to call." or "You were guessing." Under it sit the count and the exact p-value. A bracket marks the instant where the two motions are furthest apart, with the gap in points and milliseconds.

For twelve rounds the person has been comparing two things they could not see side by side. The reveal is the first time they see both at once.

## The main interaction

Three keys. `A` plays A, `B` plays B, `Space` plays X. Left arrow answers "X was A", right arrow answers "X was B". Replays are unlimited and nothing on screen says whether an answer was right until the end. Everything else stays out of the way while a test runs.

Before a test, two text fields accept what people already have in their code: `.spring(response: 0.35, dampingFraction: 0.8)`, `.snappy`, `cubic-bezier(0.4, 0, 0.2, 1) 300ms`. Springs and curves are evaluated with Apple's own `Spring` and `UnitCurve` types, so the motion under test is the motion that ships.

A second test, Limit, finds a personal threshold. It makes the difference smaller when you are right and larger when you are wrong, and settles on the smallest difference you can feel: "You can feel 9%." and, under it, "At 350 ms that is 31 ms."

## Type

One family, Helvetica Neue, set the way an eye chart or a Swiss timetable is set. The display weight is Bold and it is used large: the letters A, B and X stand 120 pt tall and the verdict runs the width of the window. Text is Medium and Regular at 13 and 15 pt. Specs and numbers are SF Mono with tabular figures, because a spec is code and a p-value has to line up with the one above it. The one exception is the row of headline figures on a result, which is set in the display weight with tabular figures (D19).

The hierarchy has three steps and no more: the thing you are looking at (a letter or a verdict), the label that names it (11 pt capitals, tracked out), and the value (mono). Everything sits on a 12-column grid with 48 pt margins, 24 pt gutters and an 8 pt unit. Rules are hairlines. Nothing has a shadow, a gradient or a rounded card.

An earlier draft set the verdict in a serif. The Exam direction drops it. One family, used with conviction, is more this app than two.

## Colour

Paper `#FBFAF7` and ink `#111111` in light. Ink ground `#111111` and paper type `#F2F0EA` in dark. Dark is the default for a test, because a dark room is where you judge motion.

One accent, vermilion `#E03A1E`, and it has one meaning: the unknown, and then the finding. During a test it marks X. At the reveal it marks the full stop of the verdict and the bracket at the largest gap. On the Bench it marks the field you are typing in and the Begin block. It is never decoration.

During a test the moving object has one colour for A, B and X, because any colour difference would break the blind. A second pair appears only on result screens: A is amber and B is blue, a pair that stays distinct for the common forms of colour blindness. They are also told apart by row, by label and by a solid or dashed line, never by colour alone.

## The three directions that were compared

Three rendered directions were built as SwiftUI mockups of the same four screens (`design/plate`, `design/instrument`, `design/exam`).

- **Plate.** A dark photographic plate with a serif verdict. It had the best reveal: exposures shaped like the object, building from faint to solid. Its bench was rounded cards and its test screen was a generic dark interface.
- **Instrument.** A bench instrument with a paper tape for the result. The tape and the ruler under the stage were good. The panels read as cards and the dark finish could have been any utility.
- **Exam.** A Swiss print eye chart. Giant letterforms, one vermilion, ruled tables. It was the only one whose identity came from the idea itself: an exam asks "which one?" and prints the answer.

Exam won. It took Plate's object-shaped exposures and Instrument's ruler and printable result slip. The refined screens for every state are in `design/final/`. The full reasoning is D11 in `DECISIONS.md`.

## The icon

An ink tile with a paper T and a vermilion square full stop. The full stop is the verdict's full stop and it is also the stimulus, the square that moves. Two faint earlier exposures of the square sit to its left, so it reads as something that has just come to rest. At 32 px the exposures fade away and the mark is a T and a stop. Ten candidates over three rounds are in `design/icon/`. The reasoning is D12 in `DECISIONS.md`.

## Motion

The app's own animation must never compete with the motion under test. Nothing in the chrome moves while a stimulus plays. Between rounds, changes are short and interruptible, and a key press during a transition takes effect at once. The reveal is the one long animation and it can be skipped with any key.

Every stimulus frame is drawn at the display's target presentation time. If the display misses a frame during X, the app says so and the play does not count.

With Reduce Motion on, chrome changes become cross-fades and the reveal appears as a still plate. The stimulus still moves, because it is the content, and it only ever plays when the person presses a key.

## Sound

Almost none. A stimulus is silent, since a sound could leak a timing cue. An answer gets one soft tick, the same tick whether it is right or wrong. The verdict gets a single low tone. Both can be turned off.

## Why this look belongs to this idea

Chronophotography was invented because motion was too fast to judge by eye. The blind ABX test comes from hi-fi, where it was invented to stop people fooling themselves. An eye exam asks "one, or two?" until the answer is known. All three are instruments for honesty about perception, and all three are spare, typographic and calm. The app borrows their manner and not their decoration.

## What this brief rules out

- Purple and blue gradients, glowing orbs, glass cards, sparkle icons, rows of rounded cards.
- A second accent colour, or vermilion used as decoration.
- Scores, streaks, confetti or any feedback during a test.
- Chrome animation while a stimulus is on screen.

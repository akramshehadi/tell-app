# Design brief: Tell

Tell is a blind test for motion. You give it two animations, it shows you an unlabelled one, and you say which it was. After twelve rounds it tells you whether you can feel the difference or whether you were guessing.

## Who it is for

People who argue about springs. A designer says 0.30 s feels snappier than 0.35 s. An engineer says nobody can tell. Today that argument ends when someone gets tired. Tell ends it with a number.

## The feeling

An eye exam crossed with a listening room. Quiet, exact and a little ceremonial. The app never cheers, never scores you with stars and never hurries you. The rigour is what makes the result worth showing to someone.

## The signature moment

The reveal. After the last answer the stage clears. Both motions replay together and leave a trail of exposures behind them, the way Étienne-Jules Marey photographed a bird in flight on one plate. The verdict sets in large type: "You can tell." or "You were guessing." Under it sit the count and the exact p-value. A bracket marks the instant where the two motions are furthest apart, with the gap in points and milliseconds.

For twelve rounds the person has been comparing two things they could not see side by side. The reveal is the first time they see both at once.

## The main interaction

Three keys. `A` plays A, `B` plays B, `Space` plays X. Left arrow answers "X was A", right arrow answers "X was B". Replays are unlimited and nothing on screen says whether an answer was right until the end. Everything else stays out of the way while a test runs.

Before a test, two text fields accept what people already have in their code: `.spring(response: 0.35, dampingFraction: 0.8)`, `.snappy`, `cubic-bezier(0.4, 0, 0.2, 1) 300ms`. Springs and curves are evaluated with Apple's own `Spring` and `UnitCurve` types, so the motion under test is the motion that ships.

A second test, Limit, finds a personal threshold. It makes the difference smaller when you are right and larger when you are wrong, and settles on the smallest difference you can feel: "You can feel 24 ms at 300 ms."

## Type

One serif for verdicts and one grotesque for the instrument. The verdict is a sentence, so it is set like one, large, in New York. Labels, counts and specs use SF Pro and SF Mono with tabular figures, small and well spaced, like the engraving on a measuring instrument. The letters A, B and X are the only large glyphs on the stage and act as the app's wordmarks.

## Colour

During a test the stage is neutral. The moving object has one colour for A, B and X, because any colour difference would break the blind. Colour appears only at the reveal: A is warm (amber) and B is cool (blue), a pair that stays distinct for the common forms of colour blindness. Both are also told apart by position and label, never by colour alone. Light and dark appearances are both designed. Dark is the plate of a chronophotograph, light is the paper of a lab notebook.

## Motion

The app's own animation must never compete with the motion under test. Nothing in the chrome moves while a stimulus plays. Between rounds, changes are short and interruptible, and a key press during a transition takes effect at once. The reveal is the one long animation and it can be skipped with any key.

Every stimulus frame is drawn at the display's target presentation time. If the display misses a frame during X, the app says so and the play does not count.

With Reduce Motion on, chrome changes become cross-fades and the reveal appears as a still plate. The stimulus still moves, because it is the content, and it only ever plays when the person presses a key.

## Sound

Almost none. A stimulus is silent, since a sound could leak a timing cue. An answer gets one soft tick, the same tick whether it is right or wrong. The verdict gets a single low tone. Both can be turned off.

## Why this look belongs to this idea

Chronophotography was invented because motion was too fast to judge by eye. The blind ABX test comes from hi-fi, where it was invented to stop people fooling themselves. An eye exam asks "one, or two?" until the answer is known. All three are instruments for honesty about perception, and all three are spare, typographic and calm. The app borrows their manner and not their decoration.

## What this brief rules out

- Purple and blue gradients, glowing orbs, glass cards, sparkle icons.
- Scores, streaks, confetti or any feedback during a test.
- Chrome animation while a stimulus is on screen.

import Foundation

/// The words of the Help window. Plain sentences, no pictures. A term between ** marks is set in bold.
enum HelpContent {
    struct Section: Identifiable {
        let title: String
        let paragraphs: [String]
        var id: String { title }
    }

    static let sections: [Section] = [
        Section(title: "How the test works", paragraphs: [
            "Tell is a blind test for motion. You paste two animations, A and B, and it plays them on a small stage.",
            "In each round you play A, B and X yourself, as often as you like and in any order. X is secretly one of the two. You say which one X was. Nothing is marked right or wrong while you go.",
            "After 12 rounds (or 24, in Settings) Tell gives an exact verdict and shows the two motions side by side on the plate, the strip of exposures on a result.",
        ]),
        Section(title: "What the verdict means", paragraphs: [
            "**You can tell.** The chance of getting this many right by guessing is 5% or less.",
            "**You were guessing.** Guessing would do this well more than one time in five.",
            "**Too close to call.** In between: more than chance would give you, not enough to be sure. A test of 24 rounds settles it more firmly.",
            "**Guessing does this well** is the chance that guessing would score as well as you did, as a share of the time. It is the p-value of the test, shown as a percentage. Copy result gives it exactly.",
            "The line under the rounds says it in plain words, such as: pure guessing does this well 3 times in 1,000.",
        ]),
        Section(title: "Reading the plate", paragraphs: [
            "After a blind test the plate draws A and B as exposures: one picture of the object in equal steps of time. The note beside Exposures gives the step.",
            "Where the pictures bunch together the motion was slow, and where they spread apart it was fast. The bracket marks the moment the two animations were furthest apart, and how far that was, in points and as a share of the travel.",
        ]),
        Section(title: "Limit", paragraphs: [
            "A Limit test finds the smallest change you can feel. Spec A is the reference. Each round plays it twice, once as it is and once changed by some amount. On the test those two plays are called A and B, in random order, and you say which was quicker, or bouncier. Spec B on the Bench is not used.",
            "**Quicker** asks which play finished sooner. **Bouncier** asks which one overshot further before it settled.",
            "Two right answers in a row make the change smaller. One wrong answer makes it larger. The **staircase** is that path, one step per round. A **turn** is where the staircase changes direction. The test ends after 8 turns, or 40 rounds. It stops sooner at either end: after eight right answers in a row at the smallest change Tell can make, or five wrong in a row at the largest.",
            "The **threshold** is the average of the last six turns: the change you get right about 71% of the time. If you were right at every size this test can make, it says so instead of giving a number. **Smallest tried** is the smallest change the test presented. If you could not feel the largest one, it says that.",
        ]),
        Section(title: "What Tell cannot know", paragraphs: [
            "It tests you on this display, today. Frame times are the targets the display was asked for, not the light it made.",
            "One test is one test. Tell never pools your tests into an average.",
            "A motion you cannot tell apart here may still differ on another display, in another light, or at the end of a long day.",
            "Reduce Motion does not stop the stimulus. The moving object is the thing under test, so it always plays. Everything around it stops animating.",
        ]),
    ]

    static let keys: [(String, String)] = [
        ("New test", "\u{2318}N"),
        ("Begin the test", "Return or \u{2318}\u{21A9} from anywhere"),
        ("Bench", "\u{2318}1"),
        ("Logbook", "\u{2318}2"),
        ("Play A, B or X", "A, B, X (Space plays X)"),
        ("Answer A or B", "\u{2190}, \u{2192}"),
        ("Step back one answer (Blind test)", "\u{2318}Z"),
        ("End the test", "\u{2318}. or Esc"),
        ("Replay the reveal", "\u{2318}R"),
        ("Run the test again", "\u{21E7}\u{2318}R"),
        ("Make it harder, or run 24 rounds", "\u{2318}D"),
        ("Copy the result", "\u{21E7}\u{2318}C"),
        ("Save card", "\u{2318}S"),
        ("Logbook: select a test", "\u{2191}, \u{2193}"),
        ("Logbook: open, close", "\u{21A9}, Esc"),
        ("Logbook: delete, undo", "\u{232B}, \u{2318}Z"),
        ("Move between controls", "Tab"),
        ("Press the focused control", "Space or \u{21A9}"),
        ("Help", "\u{2318}?"),
        ("Settings", "\u{2318},"),
        ("Close the window", "\u{2318}W"),
        ("Quit", "\u{2318}Q"),
    ]

    struct Format: Identifiable {
        let title: String
        let lines: [String]
        let example: String
        var id: String { title }
    }

    static let formats: [Format] = [
        Format(
            title: "SwiftUI",
            lines: [
                "Springs: .spring, .smooth, .snappy, .bouncy, .interpolatingSpring, .interactiveSpring.",
                "Curves: .easeIn, .easeOut, .easeInOut, .linear, .timingCurve.",
                "Every argument needs its label, as in response: 0.35. A leading \"Animation\" before the dot is fine.",
            ],
            example: ".spring(response: 0.35, dampingFraction: 0.8)"),
        Format(
            title: "CSS",
            lines: [
                "A transition or animation line, or just the timing: a cubic-bezier or one of ease, ease-in, ease-out, ease-in-out, linear, and a time in ms or s.",
                "Stepped timing is refused, because it has no smooth motion to compare.",
            ],
            example: "cubic-bezier(0.4, 0, 0.2, 1) 300ms"),
    ]
}

import Foundation

/// How far the square on the stage travels, and where it starts, so that a motion that overshoots its end still
/// has its whole peak on the stage.
public enum StageTravel {
    /// Clear stage left on each side of the travel, measured from the start and the end marks.
    public static let margin = 152.0
    public static let longest = 800.0
    /// What the peak must still leave between the square's edge and the stage's edge.
    public static let breathing = 8.0

    /// `start` is the centre of the square at rest. `reach` is `PlateGeometry.reach`: 1 for a motion that does not overshoot.
    /// Without overshoot the travel is the longest the stage allows; with it the travel gives way only as far as the
    /// peak needs, so a gentle overshoot does not shorten what the ruler measures.
    public static func slide(width: Double, objectSize: Double, reach: Double = 1) -> (start: Double, travel: Double) {
        let room = max(0, min(width - 2 * margin, longest))
        let start = (width - room) / 2
        let peakRoom = max(0, width - objectSize / 2 - breathing - start)
        return (start, min(room, peakRoom / max(reach, 1)))
    }
}

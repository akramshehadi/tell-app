import Foundation

public enum LimitAnswer {
    /// `LimitSession.answer(firstWasMore:)` means "the first interval had more of what was asked":
    /// more quickness for `.duration` (the variant is the slower one, so the reference is right),
    /// more bounce for `.bounce` (the variant is the bouncier one, so it is right). The session holds
    /// that rule in `LimitTrial.isCorrect`, so the person's pick passes through unchanged in both
    /// dimensions. It lives here, with a test, so no screen has to decide it again.
    public static func firstWasMore(pickedFirst: Bool, dimension: LimitDimension) -> Bool {
        switch dimension {
        case .duration, .bounce:
            return pickedFirst
        }
    }
}

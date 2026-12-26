# TellCore specification

TellCore is the pure logic of Tell, a blind test for interface motion. It has no UI. The app target draws and plays; TellCore decides what is true. Everything here must be covered by unit tests.

## Project layout

```
project.yml                 xcodegen spec (source of truth; Tell.xcodeproj is generated)
Sources/TellCore/           framework target TellCore (Foundation and SwiftUI for Spring and UnitCurve only)
Tests/TellCoreTests/        logic tests, no host app
Sources/Tell/               app target Tell (bundle id com.mialab.Tell)
```

- macOS deployment target 14.0. Swift language mode 5 with the Swift 6.2 compiler. `SWIFT_TREAT_WARNINGS_AS_ERRORS = YES` and `GCC_TREAT_WARNINGS_AS_ERRORS = YES` on every target.
- No third-party packages. Nothing is downloaded.
- Signing: `CODE_SIGN_IDENTITY = "-"` (sign to run locally), no team.
- Build: `xcodegen generate && xcodebuild -project Tell.xcodeproj -scheme Tell -configuration Debug -derivedDataPath ./dd build`.
- Test: `xcodebuild -project Tell.xcodeproj -scheme TellCore -derivedDataPath ./dd test`.
- All public types are `Sendable` value types unless stated. Public API carries doc comments only where the name does not say it.

## 1. Motion

```swift
public enum MotionSpec: Equatable, Hashable, Codable, Sendable {
    case spring(response: Double, dampingRatio: Double)          // seconds, zeta > 0
    case bezier(x1: Double, y1: Double, x2: Double, y2: Double, duration: Double)
    case linear(duration: Double)
}
```

`MotionSpec` members:

- `func progress(at t: Double) -> Double`. 0 at t <= 0. Springs use SwiftUI `Spring(response:dampingRatio:).value(target: 1, initialVelocity: 0, time: t)` so the numbers match what ships. Bezier solves x(u) = t / duration by Newton with a bisection fallback, then returns y(u), and returns 1 at t >= duration.
- `var settlingDuration: Double`. Springs: the first time after which |1 - progress| stays under 0.001 (compute numerically, do not trust `Spring.settlingDuration`, and document the difference in a test). Curves: `duration`.
- `var peakOvershoot: Double`. Max of progress minus 1, 0 if none.
- `func scaled(time factor: Double) -> MotionSpec`. Same shape, `factor` times slower (response or duration multiplied).
- `func withBounce(_ bounce: Double) -> MotionSpec?`. Springs only, dampingRatio = 1 - bounce.
- `var swiftUICode: String`, for example `.spring(response: 0.35, dampingFraction: 0.8)` or `.timingCurve(0.4, 0, 0.2, 1, duration: 0.3)`. `var cssCode: String?`, nil for springs.
- `var summary: String`, plain words for the UI: `spring, settles in 0.61 s, overshoots 1.5%` or `curve, 300 ms`.

## 2. Parsing

```swift
public struct ParsedSpec: Equatable, Sendable { public let spec: MotionSpec; public let dialect: Dialect; public let note: String? }
public enum Dialect: String, Codable, Sendable { case swiftUI, css, object, shorthand }
public struct SpecParseError: Error, Equatable, Sendable { public let message: String; public let suggestion: String? }
public enum SpecParser { public static func parse(_ text: String) -> Result<ParsedSpec, SpecParseError> }
```

The parser is forgiving about whitespace, a leading dot, `Animation.` prefixes, a trailing semicolon or comma, and wrappers such as `withAnimation(...)`, `.animation(..., value: x)` and `transition: transform ...`. It must accept at least:

| Input | Meaning |
|---|---|
| `.spring(response: 0.35, dampingFraction: 0.8)` | spring |
| `.spring(duration: 0.5, bounce: 0.3)`, `Spring(duration: 0.5, bounce: 0.3)` | response = duration, dampingRatio = 1 - bounce (bounce >= 0) or 1 / (1 + bounce) (bounce < 0), as SwiftUI does. Verify against `Spring(duration:bounce:)` in a test. |
| `.spring`, `.spring()` | SwiftUI default: duration 0.5, bounce 0 |
| `.smooth`, `.snappy`, `.bouncy`, each with optional `(duration:extraBounce:)` | values read from `Spring.smooth` and friends |
| `.interactiveSpring`, `.interactiveSpring(response:dampingFraction:)` | defaults 0.15 and 0.86 |
| `.interpolatingSpring(mass: 1, stiffness: 170, damping: 26)` and `(stiffness:damping:)` | response = 2 pi / sqrt(k / m), dampingRatio = c / (2 sqrt(k m)) |
| `.easeIn`, `.easeOut`, `.easeInOut`, `.linear`, each with optional `(duration: 0.3)` | SwiftUI default duration 0.35; control points (0.42, 0, 1, 1), (0, 0, 0.58, 1), (0.42, 0, 0.58, 1) |
| `.timingCurve(0.2, 0, 0, 1, duration: 0.4)` | bezier |
| `cubic-bezier(0.4, 0, 0.2, 1) 300ms`, also `300ms cubic-bezier(...)`, `0.3s` | bezier |
| `ease 200ms`, `ease-in`, `ease-out`, `ease-in-out`, `linear` with a duration | CSS keywords; `ease` is (0.25, 0.1, 0.25, 1). A CSS keyword with no duration is an error that asks for one. |
| `{ type: "spring", stiffness: 300, damping: 30, mass: 1 }`, `stiffness: 300, damping: 30` | physical spring, mass defaults to 1 |
| `300ms` or `0.3s` alone | ease-in-out curve of that duration, with a `note` saying so |

Errors are sentences a person can act on, for example `message: "dampingFraction must be above 0."` or `message: "I could not read that as an animation."` with `suggestion: "Try .spring(response: 0.35, dampingFraction: 0.8) or cubic-bezier(0.4, 0, 0.2, 1) 300ms"`. Reject non-finite numbers, durations and responses outside 0.01 to 10 seconds, damping ratio outside 0.01 to 10, and bezier x control points outside 0 to 1. Never crash on any input. Add a fuzz test that feeds 5,000 random strings.

## 3. Gap analysis

```swift
public struct Gap: Equatable, Sendable { public let maxDifference: Double; public let time: Double; public let window: Double }
public enum GapAnalysis {
    public static func gap(_ a: MotionSpec, _ b: MotionSpec) -> Gap           // maxDifference in progress units 0...1, sampled at 1 ms; window = max settling duration
    public static func exposures(_ s: MotionSpec, count: Int, window: Double) -> [Double]   // progress at count equal time steps from 0 to window inclusive
    public static func isBelowDisplayResolution(_ gap: Gap, travelPoints: Double, scale: Double) -> Bool  // true when maxDifference * travel is under one device pixel
}
```

## 4. Statistics

```swift
public enum Stats {
    public static func binomialTail(correct: Int, of n: Int) -> Double       // P(X >= correct), p = 0.5, exact
    public static func formatP(_ p: Double) -> String                        // "0.003", "0.073", "< 0.001", "1.000"
}
public enum Verdict: String, Codable, Sendable { case canTell, tooClose, guessing }
// canTell: p <= 0.05. guessing: p > 0.20. tooClose: otherwise.
```

## 5. The Tell test (ABX)

```swift
public enum Stimulus: String, Codable, Sendable { case a, b, x }
public struct TellTrial: Equatable, Codable, Sendable { public let xIsA: Bool; public var plays: [Stimulus: Int]; public var answerIsA: Bool?; public var answerSeconds: Double? ; public var isCorrect: Bool? { get } }
public struct TellSession: Equatable, Codable, Sendable {
    public init(a: MotionSpec, b: MotionSpec, rounds: Int, using rng: inout some RandomNumberGenerator)   // rounds 12 or 24; each xIsA is an independent fair coin
    public var currentIndex: Int { get }                 // 0-based; equals rounds when finished
    public var isFinished: Bool { get }
    public var canAnswer: Bool { get }                   // X has been played at least once in the current trial
    public mutating func recordPlay(_ s: Stimulus)
    public mutating func voidLastPlay(_ s: Stimulus)     // a late frame happened; that play does not count
    public mutating func answer(xIsA: Bool, after seconds: Double) throws   // throws if !canAnswer or finished
    public mutating func undoLastAnswer() -> Bool        // steps back one trial, clears its answer; false at trial 0
    public func spec(for s: Stimulus) -> MotionSpec      // resolves X for the current trial
    public var result: TellResult? { get }               // nil until finished
}
public struct TellResult: Equatable, Codable, Sendable { public let correct: Int; public let rounds: Int; public let pValue: Double; public let verdict: Verdict; public let gap: Gap; public let medianAnswerSeconds: Double }
```

`TellSession` must not expose correctness for an unfinished session through any public member other than `xIsA` on the trial (the UI needs it to play X; keep that access `internal` to the module behind `spec(for:)` if you can, and test that `Codable` output is the only other place it appears).

## 6. The Limit test (staircase)

Two-interval forced choice. Each trial plays the reference and a variant in random order, and the person says which was quicker (dimension `.duration`) or bouncier (dimension `.bounce`).

```swift
public enum LimitDimension: String, Codable, Sendable { case duration, bounce }
public struct LimitTrial: Equatable, Codable, Sendable { public let delta: Double; public let variantFirst: Bool; public var answeredFirst: Bool?; public var isCorrect: Bool? { get } }
public struct LimitSession: Equatable, Codable, Sendable {
    public init(reference: MotionSpec, dimension: LimitDimension, using rng: inout some RandomNumberGenerator) throws  // .bounce needs a spring
    public var current: LimitTrial? { get }              // nil when finished
    public func specs(for trial: LimitTrial) -> (first: MotionSpec, second: MotionSpec)
    public mutating func answer(firstWasMore: Bool, using rng: inout some RandomNumberGenerator)
    public var isFinished: Bool { get }
    public var reversals: Int { get }
    public var trials: [LimitTrial] { get }
    public var result: LimitResult? { get }
}
public struct LimitResult: Equatable, Codable, Sendable { public let threshold: Double; public let dimension: LimitDimension; public let trials: Int; public let reversals: Int; public let hitCeiling: Bool; public let hitFloor: Bool }
```

Rules:

- `.duration`: the variant is the reference scaled in time by `1 + delta`, so it is slower. `delta` starts at 0.40. The correct answer is the interval holding the reference ("quicker").
- `.bounce`: the variant has bounce increased by `delta` (absolute, damping ratio lowered). `delta` starts at 0.30. The correct answer is the interval holding the variant ("bouncier"). Clamp so damping ratio stays at or above 0.05.
- Two-down one-up: after two correct answers in a row delta shrinks, after one wrong answer it grows. This converges on 70.7% correct.
- Step: multiply or divide by 1.5 until the second reversal, then by 1.2.
- Floor 0.005, ceiling 1.0 for duration and the largest legal value for bounce. Stop after 8 reversals or 40 trials, whichever comes first, or sooner at a bound: after `floorRun` = 8 right answers in a row at the floor (result: `hitFloor`, threshold = floor), or after `ceilingRun` = 5 wrong answers in a row at the ceiling (result: `hitCeiling`, threshold = ceiling).
- `threshold` is the geometric mean of delta at the last 6 reversals (or of all reversals if fewer). `hitFloor` or `hitCeiling` is set when the staircase spent its last 6 trials pinned there.
- A simulated observer test must show convergence: an observer who is right with probability given by a known psychometric function with true threshold 0.10 gets a median estimate between 0.07 and 0.14 over 400 seeded runs.

## 7. Frame log

```swift
public struct FrameLog: Sendable {
    public init(expectedInterval: Double)
    public mutating func record(timestamp: Double)
    public var frameCount: Int { get }
    public var lateFrames: Int { get }          // gaps over 1.5 x expectedInterval
    public var worstGap: Double { get }
    public var isClean: Bool { get }
}
```

## 8. Logbook

```swift
public struct LogEntry: Identifiable, Equatable, Codable, Sendable {
    public let id: UUID; public let date: Date
    public let kind: Kind                       // .tell(a: MotionSpec, b: MotionSpec, aText: String, bText: String, result: TellResult) or .limit(reference: MotionSpec, referenceText: String, result: LimitResult)
    public let stimulus: String                 // "slide", "sheet", "scale"
    public let refreshRate: Double
}
public struct Logbook: Equatable, Codable, Sendable {
    public private(set) var entries: [LogEntry]          // newest first
    public mutating func add(_ e: LogEntry); public mutating func remove(id: UUID) -> LogEntry?; public mutating func insert(_ e: LogEntry)   // insert restores by date order, for undo
    public static func load(from url: URL) -> Logbook    // missing file gives an empty logbook; a corrupt file is renamed to logbook.corrupt-<timestamp>.json and an empty logbook is returned with `recoveredFromCorruption = true`
    public func save(to url: URL) throws                 // atomic write, creates the directory
}
```

The file format carries a `version: 1` field. Loading a file with a higher version does not overwrite it: return it read-only flagged `isFromNewerVersion`.

## 9. Result text

`ResultText.tell(_:a:b:)` and `ResultText.limit(_:reference:refreshRate:)` return the plain-text summary used by Copy Result, for example:

```
Tell: blind test, 12 rounds
A  .spring(response: 0.35, dampingFraction: 0.8)
B  .spring(response: 0.30, dampingFraction: 0.8)
11 of 12 correct, p = 0.003. You can tell.
Largest gap 9.4% of the travel at 100 ms.
```

Verdict sentences: `You can tell.`, `Too close to call.`, `You were guessing.` Limit sentence: `You can feel a 9% change in duration. At 300 ms that is 27 ms.` or `You can feel a change of 0.12 in bounce.` Numbers use a fixed `en_US_POSIX` format so tests are stable.

## Tests

Use XCTest. Test behaviour through the public API. Required coverage: every row of the parser table plus 15 malformed inputs and the fuzz test; spring progress against the closed form; bezier end points, monotone x, and the known value of CSS `ease` at t = 0.5 (0.8024); settling duration; gap for identical specs is 0 and for 0.35 against 0.30 response is 0.094 plus or minus 0.002 near 100 ms; binomial tails for (12, 12), (11, 12), (9, 12), (6, 12), (0, 12) and (24, 24); verdict thresholds at the boundaries; TellSession state machine including undo, voided plays and the throw when X was not played; a seeded check that xIsA is roughly balanced over 10,000 trials; LimitSession rules and the simulated observer; FrameLog; Logbook round trip, corrupt file recovery, newer version; ResultText exact strings.

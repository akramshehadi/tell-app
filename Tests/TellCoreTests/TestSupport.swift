import XCTest
@testable import TellCore

/// Deterministic generator so seeded tests do not depend on the system RNG.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

func assertSpring(
    _ spec: MotionSpec?, response: Double, ratio: Double, accuracy: Double = 1e-9,
    file: StaticString = #filePath, line: UInt = #line
) {
    guard case let .spring(r, z)? = spec else {
        return XCTFail("Expected a spring, got \(String(describing: spec))", file: file, line: line)
    }
    XCTAssertEqual(r, response, accuracy: accuracy, "response", file: file, line: line)
    XCTAssertEqual(z, ratio, accuracy: accuracy, "damping ratio", file: file, line: line)
}

func assertBezier(
    _ spec: MotionSpec?, _ points: [Double], duration: Double, accuracy: Double = 1e-9,
    file: StaticString = #filePath, line: UInt = #line
) {
    guard case let .bezier(x1, y1, x2, y2, d)? = spec else {
        return XCTFail("Expected a bezier, got \(String(describing: spec))", file: file, line: line)
    }
    for (actual, expected) in zip([x1, y1, x2, y2], points) {
        XCTAssertEqual(actual, expected, accuracy: accuracy, file: file, line: line)
    }
    XCTAssertEqual(d, duration, accuracy: accuracy, "duration", file: file, line: line)
}

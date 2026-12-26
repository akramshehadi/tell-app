import Foundation

enum Choice: Equatable {
    case a, b
}

struct Trial: Equatable {
    var xIsA: Bool
    var answer: Choice?
    var voided = false

    var isCorrect: Bool? { answer.map { ($0 == .a) == xIsA } }
}

struct Verdict: Equatable {
    let correct: Int
    let valid: Int
    let voided: Int
    let pValue: Double

    var canTell: Bool { pValue < 0.05 }

    var text: String {
        if valid == 0 { return "No valid trials." }
        let p = pValue < 0.0005 ? "p < 0.001" : String(format: "p = %.3f", pValue)
        let tail = canTell ? "You can tell." : "That is what guessing looks like."
        let void = voided > 0 ? " (\(voided) voided for dropped frames)" : ""
        return "\(correct) of \(valid), \(p). \(tail)\(void)"
    }
}

struct Session {
    static let defaultLength = 12
    var trials: [Trial]

    init(trials: [Trial]) {
        self.trials = trials
    }

    // Balanced so X is A exactly half the time, then shuffled.
    init<G: RandomNumberGenerator>(length: Int = Session.defaultLength, using generator: inout G) {
        var flags = (0..<length).map { $0 % 2 == 0 }
        flags.shuffle(using: &generator)
        trials = flags.map { Trial(xIsA: $0) }
    }

    var currentIndex: Int? { trials.firstIndex { $0.answer == nil } }
    var isComplete: Bool { currentIndex == nil }

    var verdict: Verdict {
        let answered = trials.filter { $0.answer != nil }
        let valid = answered.filter { !$0.voided }
        let correct = valid.filter { $0.isCorrect == true }.count
        return Verdict(correct: correct, valid: valid.count, voided: answered.count - valid.count,
                       pValue: Session.binomialTail(correct: correct, of: valid.count))
    }

    // P(X >= k) for X ~ Binomial(n, 0.5).
    static func binomialTail(correct k: Int, of n: Int) -> Double {
        if k <= 0 { return 1 }
        if k > n { return 0 }
        var choose = 1.0
        var sum = 0.0
        for i in 0...n {
            if i > 0 { choose = choose * Double(n - i + 1) / Double(i) }
            if i >= k { sum += choose }
        }
        return sum / pow(2, Double(n))
    }
}

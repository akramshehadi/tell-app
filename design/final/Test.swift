import SwiftUI

enum Stage {
    static let x0: CGFloat = 200          // start registration, 0 pt
    static let x1: CGFloat = 1000         // end registration, 800 pt: the ruler is true scale
    static let y: CGFloat = 72
    static let h: CGFloat = 200
    static var cy: CGFloat { y + h / 2 }
}

/// Wide band like a printed chart, registration marks at start and end, a ruler under it,
/// the measured refresh rate in the top right corner.
struct StageBand: View {
    let th: Theme
    let progress: Double      // object position, 0 at start, 1 at end
    var body: some View {
        let y = Stage.y, h = Stage.h, cy = Stage.cy
        let ox = Stage.x0 + CGFloat(progress) * (Stage.x1 - Stage.x0)
        ZStack(alignment: .topLeading) {
            canvas { ctx in
                ctx.fill(Path(CGRect(x: G.margin, y: y, width: G.width, height: h)), with: .color(th.band))
                ctx.stroke(Path(CGRect(x: G.margin + 0.5, y: y + 0.5, width: G.width - 1, height: h - 1)),
                           with: .color(th.hair), lineWidth: 1)
                // registration marks: line through the band, short tail above, crosshair circle
                for mx in [Stage.x0, Stage.x1] {
                    ctx.stroke(seg(mx, y - 8, mx, y + h), with: .color(th.mute), lineWidth: 1)
                    ctx.stroke(seg(mx - 12, cy, mx + 12, cy), with: .color(th.mute), lineWidth: 1)
                    ctx.stroke(Path(ellipseIn: CGRect(x: mx - 8, y: cy - 8, width: 16, height: 16)),
                               with: .color(th.mute), lineWidth: 1)
                }
                // ruler: the band's lower edge is the 0 line, ticks hang from it, 1 pt = 1 pt
                let base = y + h
                for k in 0...80 {
                    let x = Stage.x0 + CGFloat(k) * 10
                    let major = k % 10 == 0
                    ctx.stroke(seg(x, base, x, base + (major ? 12 : 5)),
                               with: .color(major ? th.ink : th.mute), lineWidth: 1)
                }
                // the stimulus object, 40 pt square at 4 pt radius
                let s = Theme.objectSize
                ctx.fill(Path(roundedRect: CGRect(x: ox - s / 2, y: cy - s / 2, width: s, height: s),
                              cornerRadius: Theme.objectRadius), with: .color(th.ink))
            }
            Layer {
                label("Stage  \u{00B7}  Slide", th, x: G.margin + 14, base: y + 22, size: 9.5)
                cap("160 Hz", mono(10.5, .medium), size: 10.5, color: th.mute,
                    x: G.right - 14 - 80, base: y + 22, width: 80, trailing: true)
                ForEach(0..<9, id: \.self) { k in
                    let x = Stage.x0 + CGFloat(k) * 100
                    cap(k == 8 ? "800 pt" : "\(k * 100)", mono(9.5), size: 9.5, color: th.mute,
                        x: x - 30, base: y + h + 29, width: 60, centered: true)
                }
                label("Travel, pt", th, x: G.margin, base: y + h + 29, size: 9.5)
            }
        }
    }
}

enum LetterState { case idle, playing }

/// A play control: the big letter is the key. Playing is drawn inverted, so it never moves.
struct LetterCell: View {
    let th: Theme
    let letter: String
    let key: String
    let col: Int, span: Int
    let state: LetterState
    let keyW: CGFloat
    static let top: CGFloat = 326
    static let height: CGFloat = 152
    var body: some View {
        let size: CGFloat = 172
        let x = G.x(col), w = G.w(span)
        let isX = letter == "X"
        let playing = state == .playing
        let fill: Color = isX ? th.accent : th.ink
        let glyph: Color = playing ? (isX ? th.onAccent : th.onInk) : (isX ? th.accent : th.ink)
        Layer {
            if playing {
                rect(x, LetterCell.top, w, LetterCell.height, fill)
            } else {
                rect(x, LetterCell.top, w, 1, th.ink)
                rect(x, LetterCell.top + LetterCell.height - 1, w, 1, th.hair)
            }
            cap(letter, HN.f("Bold", size), size: size, color: glyph, x: x + 16, base: LetterCell.top + 14 + 123,
                tracking: -3, lsb: bearing(letter, "HelveticaNeue-Bold", size))
            label("Play \(letter)", th, x: x, base: 508, size: 10.5, color: th.ink, bold: true)
            keycap(key, th, x: x + w - keyW, y: 492, w: keyW)
        }
    }
}

enum AnswerState { case disabled, enabled }

struct AnswerControl: View {
    let th: Theme
    let text: String, arrow: String, caption: String
    let x: CGFloat, w: CGFloat
    let state: AnswerState
    var body: some View {
        let on = state == .enabled
        let c: Color = on ? th.ink : th.faint
        Layer {
            frameRect(x, 540, w, 64, c, 2)
            cap(withX(text, th, c).font(HN.f("Bold", 28)).tracking(-0.5), size: 28, x: x + 22, base: 584)
            cap(arrow, HN.f("Medium", 26), size: 26, color: c, x: x, base: 584, width: w - 22, trailing: true)
            cap(caption, mono(10.5), size: 10.5, color: th.mute, x: x, base: 626)
        }
    }
}

/// Progress as strokes. Answered strokes are heavy, the current one is vermilion, the rest hairline.
/// Never right or wrong.
struct ProgressStrokes: View {
    let th: Theme
    let count: Int
    let done: Int
    var body: some View {
        Layer {
            ForEach(0..<count, id: \.self) { i in
                let isDone = i < done
                let isNow = i == done
                rect(G.x(i + 1), 660, isDone || isNow ? 4 : 1, 28,
                     isDone ? th.ink : (isNow ? th.accent : th.faint))
            }
        }
    }
}

enum TestMode { case tell, limit }

struct TestScreen: View {
    let th: Theme
    var mode: TestMode = .tell
    var playing: String? = nil
    var answersEnabled = false
    var progress: Double = 1        // where the object is
    var done = 4

    var body: some View {
        let tell = mode == .tell
        let st: (String) -> LetterState = { l in playing == l ? .playing : .idle }
        WindowFrame(th, title: tell ? "Tell \u{2014} Test" : "Tell \u{2014} Limit test") {
            ZStack(alignment: .topLeading) {
                th.bg
                Header(th: th, section: tell ? "Test" : "Limit",
                       echo: tell ? "Slide  \u{00B7}  Tell  \u{00B7}  12 rounds" : "Slide  \u{00B7}  Limit  \u{00B7}  Duration")
                StageBand(th: th, progress: progress)
                if tell {
                    LetterCell(th: th, letter: "A", key: "A", col: 1, span: 4, state: st("A"), keyW: 24)
                    LetterCell(th: th, letter: "B", key: "B", col: 5, span: 4, state: st("B"), keyW: 24)
                    LetterCell(th: th, letter: "X", key: "SPACE", col: 9, span: 4, state: st("X"), keyW: 62)
                } else {
                    LetterCell(th: th, letter: "A", key: "A", col: 1, span: 6, state: st("A"), keyW: 24)
                    LetterCell(th: th, letter: "B", key: "B", col: 7, span: 6, state: st("B"), keyW: 24)
                }
                let s: AnswerState = answersEnabled ? .enabled : .disabled
                if tell {
                    Layer {
                        cap(withX("Which was X?", th).font(HN.f("Bold", 64)).tracking(-2.4), size: 64,
                            x: G.x(1), base: 584, lsb: bearing("W", "HelveticaNeue-Bold", 64))
                    }
                    AnswerControl(th: th, text: "X is A", arrow: "\u{2190}",
                                  caption: answersEnabled ? "Left arrow" : "Play X first",
                                  x: G.x(7), w: G.w(3), state: s)
                    AnswerControl(th: th, text: "X is B", arrow: "\u{2192}",
                                  caption: answersEnabled ? "Right arrow" : "Play X first",
                                  x: G.x(10), w: G.w(3), state: s)
                    ProgressStrokes(th: th, count: 12, done: done)
                    Layer {
                        label("Round \(done + 1) of 12", th, x: G.x(1), base: 716, size: 10.5, color: th.ink, bold: true)
                        cap("Nothing is marked right or wrong until the end.", mono(10.5), size: 10.5,
                            color: th.mute, x: G.x(7), base: 716, width: G.w(6), trailing: true)
                    }
                } else {
                    Layer {
                        cap(Text("Which was quicker?").font(HN.f("Bold", 64)).tracking(-2.4).foregroundColor(th.ink),
                            size: 64, x: G.x(1), base: 584, lsb: bearing("W", "HelveticaNeue-Bold", 64))
                    }
                    AnswerControl(th: th, text: "A", arrow: "\u{2190}",
                                  caption: answersEnabled ? "A was quicker" : "Play A and B first",
                                  x: G.x(9), w: G.w(2), state: s)
                    AnswerControl(th: th, text: "B", arrow: "\u{2192}",
                                  caption: answersEnabled ? "B was quicker" : "Play A and B first",
                                  x: G.x(11), w: G.w(2), state: s)
                    ProgressStrokes(th: th, count: 8, done: 3)
                    Layer {
                        label("Round 9", th, x: G.x(1), base: 716, size: 10.5, color: th.ink, bold: true)
                        label("Reversal 3 of 8", th, x: G.x(3), base: 716, size: 10.5, color: th.ink, bold: true)
                        cap("Nothing is marked right or wrong.", mono(10.5), size: 10.5,
                            color: th.mute, x: G.x(7), base: 716, width: G.w(6), trailing: true)
                    }
                }
            }
        }
    }
}

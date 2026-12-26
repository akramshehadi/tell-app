import SwiftUI

/// Wide band like a printed chart, with registration marks at start and end.
struct StageBand: View {
    let th: Theme
    let y: CGFloat, h: CGFloat
    var body: some View {
        let x0 = G.x(2), x1 = G.x(11) + G.col
        let cy = y + h / 2
        Layer {
            Rectangle().fill(th.band).frame(width: G.width, height: h).offset(x: G.margin, y: y)
            Rectangle().strokeBorder(th.hair, lineWidth: 1).frame(width: G.width, height: h).offset(x: G.margin, y: y)
            ForEach([x0, x1], id: \.self) { mx in
                rect(mx - 0.5, y - 10, 1, h + 20, th.mute)
                rect(mx - 12, cy - 0.5, 24, 1, th.mute)
                Circle().strokeBorder(th.mute, lineWidth: 1).frame(width: 16, height: 16).offset(x: mx - 8, y: cy - 8)
            }
            // the object, at rest at its end position: one solid bar
            rect(x1 - 9, cy - 44, 18, 88, th.ink)
        }
    }
}

struct PlayControl: View {
    let th: Theme
    let letter: String, key: String
    let col: Int
    let playing: Bool
    let keyW: CGFloat
    var body: some View {
        let size: CGFloat = 250
        let x = G.x(col), w = G.w(4)
        Layer {
            rect(x, 242, w, 1, th.hair)
            cap(letter, HN.f("Bold", size), size: size, color: playing ? th.accent : th.ink,
                x: x, base: 452, tracking: -4, lsb: bearing(letter, "HelveticaNeue-Bold", size))
            rect(x, 474, w, 1, th.hair)
            label("Play \(letter)", th, x: x, base: 503, size: 10.5, color: playing ? th.accent : th.ink, bold: true)
            // key hint, small
            frameRect(x + w - keyW, 486, keyW, 24, th.mute, 1)
            cap(key, mono(11, .medium), size: 11, color: th.ink, x: x + w - keyW, base: 502, width: keyW, centered: true)
        }
    }
}

struct AnswerControl: View {
    let th: Theme
    let text: String, arrow: String
    let x: CGFloat
    var body: some View {
        Layer {
            frameRect(x, 552, G.w(3), 76, th.ink, 2)
            cap(text, HN.f("Bold", 32), size: 32, color: th.ink, x: x + 22, base: 602, tracking: -0.6)
            cap(arrow, HN.f("Medium", 30), size: 30, color: th.ink, x: x, base: 602,
                width: G.w(3) - 22, trailing: true)
        }
    }
}

struct ProgressStrokes: View {
    let th: Theme
    let done: Int
    var body: some View {
        Layer {
            ForEach(0..<12, id: \.self) { i in
                let heavy = (i + 1) % 3 == 0
                let h: CGFloat = heavy ? 38 : 24
                let w: CGFloat = heavy ? 3 : 1.5
                rect(G.x(i + 1), 690 - h, w, h, i < done ? th.ink : th.faint)
            }
        }
    }
}

struct TestScreen: View {
    let th: Theme
    var body: some View {
        WindowFrame(th, title: "Tell \u{2014} Test") {
            ZStack(alignment: .topLeading) {
                th.bg
                Header(th: th, section: "Test")
                StageBand(th: th, y: 84, h: 124)
                PlayControl(th: th, letter: "A", key: "A", col: 1, playing: false, keyW: 24)
                PlayControl(th: th, letter: "B", key: "B", col: 5, playing: false, keyW: 24)
                PlayControl(th: th, letter: "X", key: "SPACE", col: 9, playing: true, keyW: 62)
                Layer {
                    let q: Text = Text("\(Text("Which was ").foregroundColor(th.ink))\(Text("X").foregroundColor(th.accent))\(Text("?").foregroundColor(th.ink))")
                    cap(q.font(HN.f("Bold", 80)).tracking(-3), size: 80, x: G.x(1), base: 628)
                }
                AnswerControl(th: th, text: "X is A", arrow: "\u{2190}", x: G.x(7))
                AnswerControl(th: th, text: "X is B", arrow: "\u{2192}", x: G.x(10))
                ProgressStrokes(th: th, done: 4)
                Layer {
                    label("Round 5 of 12", th, x: G.x(1), base: 716, size: 10.5, color: th.ink, bold: true)
                }
            }
        }
    }
}

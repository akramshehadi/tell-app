import SwiftUI

struct LogRow {
    let date: String, verdict: String, a: String, b: String, count: String, p: String
}

let logRows: [LogRow] = [
    LogRow(date: "26 Dec  14:32", verdict: "You can tell.", a: ".spring(response: 0.35)", b: ".spring(response: 0.30)", count: "11 of 12", p: "0.003"),
    LogRow(date: "26 Dec  11:05", verdict: "You were guessing.", a: ".spring(response: 0.30)", b: ".spring(response: 0.31)", count: "6 of 12", p: "0.613"),
    LogRow(date: "25 Dec  22:40", verdict: "Too close to call.", a: ".snappy", b: ".smooth", count: "9 of 12", p: "0.073"),
    LogRow(date: "24 Dec  09:18", verdict: "You can feel 9%.", a: "cubic-bezier(0.4, 0, 0.2, 1) 350ms", b: "duration, 9% shorter", count: "24 rounds", p: "\u{2014}"),
    LogRow(date: "22 Dec  17:51", verdict: "You can tell.", a: "cubic-bezier(0.4, 0, 0.2, 1) 300ms", b: "cubic-bezier(0, 0, 0.2, 1) 300ms", count: "12 of 12", p: "0.0002"),
    LogRow(date: "19 Dec  13:07", verdict: "You were guessing.", a: ".bouncy", b: ".spring(duration: 0.5, bounce: 0.3)", count: "5 of 12", p: "0.806"),
    LogRow(date: "15 Dec  10:26", verdict: "You can feel 14%.", a: ".spring(duration: 0.5)", b: "duration, 14% shorter", count: "31 rounds", p: "\u{2014}"),
]

struct LogbookScreen: View {
    let th: Theme
    var selected = 2
    var body: some View {
        let top: CGFloat = 214, rowH: CGFloat = 56
        let cols: [(String, Int, Bool)] = [("Date", 1, false), ("Verdict", 3, false), ("Spec A", 5, false),
                                           ("Spec B", 8, false), ("Count", 11, false), ("P", 12, true)]
        WindowFrame(th, title: "Tell \u{2014} Logbook") {
            ZStack(alignment: .topLeading) {
                th.bg
                Header(th: th, section: "Logbook", echo: "7 tests  \u{00B7}  4 tell, 3 limit")
                Layer {
                    cap("Logbook", HN.f("Bold", 72), size: 72, color: th.ink, x: G.x(1), base: 140, tracking: -2.4,
                        lsb: bearing("L", "HelveticaNeue-Bold", 72))
                    // table header
                    rect(G.margin, 168, G.width, 2, th.ink)
                    ForEach(0..<cols.count, id: \.self) { k in
                        let c = cols[k]
                        label(c.0, th, x: G.x(c.1), base: 196, size: 9.5,
                              width: c.2 ? G.w(1) : nil, trailing: c.2)
                    }
                    rect(G.margin, top - 1, G.width, 1, th.ink)
                    // rows
                    ForEach(0..<logRows.count, id: \.self) { i in
                        let r = logRows[i]
                        let y = top + CGFloat(i) * rowH
                        let sel = i == selected
                        let main: Color = sel ? th.bg : th.ink
                        let sub: Color = sel ? th.bg.opacity(0.78) : th.mute
                        if sel {
                            rect(G.margin - 12, y, G.width + 24, rowH, th.ink)
                        } else if i > 0 {
                            rect(G.margin, y, G.width, 1, th.hair)
                        }
                        cap(r.date, mono(11), size: 11, color: sub, x: G.x(1), base: y + 33)
                        cap(r.verdict, HN.f("Bold", 16), size: 16, color: main, x: G.x(3), base: y + 34, tracking: -0.2)
                        cap(r.a, mono(10.5), size: 10.5, color: main, x: G.x(5), base: y + 33)
                        cap(r.b, mono(10.5), size: 10.5, color: main, x: G.x(8), base: y + 33)
                        cap(r.count, mono(11), size: 11, color: main, x: G.x(11), base: y + 33)
                        cap(r.p, mono(11, .medium), size: 11, color: main, x: G.x(12), base: y + 33,
                            width: G.w(1), trailing: true)
                    }
                    rect(G.margin, top + CGFloat(logRows.count) * rowH, G.width, 1, th.ink)
                }
                ActionRow(th: th, items: [("Copy result", "\u{21E7}\u{2318}C"), ("Save card", "\u{2318}S"),
                                          ("Run again", "\u{21E7}\u{2318}R"), ("Delete", "\u{232B}")], y: 646)
            }
        }
    }
}

struct LogbookEmptyScreen: View {
    let th: Theme
    var body: some View {
        WindowFrame(th, title: "Tell \u{2014} Logbook") {
            ZStack(alignment: .topLeading) {
                th.bg
                Header(th: th, section: "Logbook", echo: "")
                Layer {
                    let size: CGFloat = 76
                    cap("No tests yet.", HN.f("Bold", size), size: size, color: th.ink, x: G.x(1), base: 168,
                        tracking: -2.6, lsb: bearing("N", "HelveticaNeue-Bold", size))
                    cap("Finished tests are kept here,", HN.f("Bold", size), size: size, color: th.mute, x: G.x(1), base: 168 + 88,
                        tracking: -2.6, lsb: bearing("F", "HelveticaNeue-Bold", size))
                    cap("on this Mac.", HN.f("Bold", size), size: size, color: th.mute, x: G.x(1), base: 168 + 176,
                        tracking: -2.6, lsb: bearing("o", "HelveticaNeue-Bold", size))
                }
            }
        }
    }
}

import SwiftUI
import AppKit

@main
struct Mock {
    @MainActor static func main() {
        let out = "out/"
        let objX = motionTell.b.p(0.12)      // X is mid-flight
        let objB = motionTell.b.p(0.10)

        var named: [String: CGImage] = [:]
        func add(_ n: String, _ img: CGImage) { named[n] = img; writePNG(img, "\(out)\(n).png"); print(n, img.width, img.height) }

        for (mode, th) in [("light", Theme.light), ("dark", Theme.dark)] {
            add("bench-\(mode)", renderImage(BenchScreen(th: th)))
            add("reveal-tell-\(mode)", renderImage(RevealScreen(th: th, data: dataCan)))
        }
        // Test: light has X playing with answers disabled, dark has B replayed with answers enabled
        add("test-light", renderImage(TestScreen(th: .light, playing: "X", answersEnabled: false, progress: objX)))
        add("test-dark", renderImage(TestScreen(th: .dark, playing: "B", answersEnabled: true, progress: objB)))
        add("reveal-guess-dark", renderImage(RevealScreen(th: .dark, data: dataGuess)))
        add("limit-test-dark", renderImage(TestScreen(th: .dark, mode: .limit, playing: nil, answersEnabled: true, progress: 1)))
        add("limit-result-light", renderImage(LimitResultScreen(th: .light)))
        add("logbook-light", renderImage(LogbookScreen(th: .light)))
        add("logbook-empty-dark", renderImage(LogbookEmptyScreen(th: .dark)))
        add("bench-error-light", renderImage(BenchScreen(th: .light, error: true)))

        // 2 x 2 contact sheets, 2400 x 1560 px; each window at 1200 x 780 px (half scale)
        func sheet(_ name: String, _ keys: [String]) {
            let cs = CGColorSpace(name: CGColorSpace.sRGB)!
            let ctx = CGContext(data: nil, width: 2400, height: 1560, bitsPerComponent: 8, bytesPerRow: 0,
                                space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            ctx.setFillColor(CGColor(red: 0.80, green: 0.79, blue: 0.76, alpha: 1))
            ctx.fill(CGRect(x: 0, y: 0, width: 2400, height: 1560))
            ctx.interpolationQuality = .high
            for (k, key) in keys.enumerated() {
                let cx = CGFloat(k % 2) * 1200
                let cy = CGFloat(1 - k / 2) * 780
                ctx.draw(named[key]!, in: CGRect(x: cx, y: cy, width: 1200, height: 780))
            }
            writePNG(ctx.makeImage()!, "\(out)\(name).png")
        }
        sheet("sheet-a", ["bench-light", "bench-dark", "test-light", "test-dark"])
        sheet("sheet-b", ["reveal-tell-light", "reveal-guess-dark", "limit-result-light", "limit-test-dark"])
        sheet("sheet-c", ["logbook-light", "logbook-empty-dark", "bench-error-light", "reveal-tell-dark"])

        for (n, m) in [("tell", motionTell), ("guess", motionGuess)] {
            print(n, "peak t", m.peak.t, "diff", m.peak.diff, "pt", m.gapPt, "ms", m.atMs, "pct", m.gapPct)
        }
        let sc = Staircase()
        print("reversals", sc.reversals.count, sc.reversals.map { $0 + 1 }, "threshold", sc.threshold,
              "ms@350", 350 * sc.threshold / 100)
    }
}

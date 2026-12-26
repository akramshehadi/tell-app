import SwiftUI
import AppKit

@main
struct Mock {
    @MainActor static func main() {
        let out = "out/"
        let imgs: [(String, CGImage)] = [
            ("1-bench-dark", renderImage(BenchScreen(th: .dark))),
            ("2-test-dark", renderImage(TestScreen(th: .dark))),
            ("3-reveal-dark", renderImage(RevealScreen(th: .dark, title: "Tell \u{2014} Result"))),
            ("4-reveal-light", renderImage(RevealScreen(th: .light, title: "Tell \u{2014} Result"))),
        ]
        for (n, i) in imgs { writePNG(i, "\(out)\(n).png"); print(n, i.width, i.height) }

        // 2 x 2 contact sheet, 2400 x 1560 px; each window at 1200 x 780 px (half scale)
        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        let ctx = CGContext(data: nil, width: 2400, height: 1560, bitsPerComponent: 8, bytesPerRow: 0,
                            space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.setFillColor(CGColor(red: 0.80, green: 0.79, blue: 0.76, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: 2400, height: 1560))
        ctx.interpolationQuality = .high
        for (k, (_, img)) in imgs.enumerated() {
            let cx = CGFloat(k % 2) * 1200
            let cy = CGFloat(1 - k / 2) * 780
            ctx.draw(img, in: CGRect(x: cx, y: cy, width: 1200, height: 780))
        }
        writePNG(ctx.makeImage()!, "\(out)sheet.png")
        print("peak", gapPeak.t, gapPeak.diff, "travel", travelPt)
    }
}

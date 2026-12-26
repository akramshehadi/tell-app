import SwiftUI
import AppKit
import ImageIO
import UniformTypeIdentifiers

@MainActor
func render<V: View>(_ view: V) -> CGImage {
    let r = ImageRenderer(content: view)
    r.scale = 2
    guard let img = r.cgImage else { fatalError("render failed") }
    return img
}

func writePNG(_ img: CGImage, _ path: String) {
    let url = URL(fileURLWithPath: path)
    guard let d = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else { fatalError("dest") }
    CGImageDestinationAddImage(d, img, nil)
    if !CGImageDestinationFinalize(d) { fatalError("write failed \(path)") }
    print("wrote", path, img.width, "x", img.height)
}

@main
struct Mock {
    @MainActor
    static func main() {
        _ = NSApplication.shared
        let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "out"
        try? FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)

        let shots: [(String, CGImage)] = [
            ("1-bench-dark", render(WindowFrame(theme: .dark) { BenchScreen() })),
            ("2-test-dark", render(WindowFrame(theme: .dark) { TestScreen() })),
            ("3-reveal-dark", render(WindowFrame(theme: .dark) { RevealScreen() })),
            ("4-reveal-light", render(WindowFrame(theme: .light) { RevealScreen() })),
        ]
        for (n, i) in shots { writePNG(i, "\(out)/\(n).png") }

        // 2 x 2 contact sheet, 2400 x 1560 px.
        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        let ctx = CGContext(data: nil, width: 2400, height: 1560, bitsPerComponent: 8, bytesPerRow: 0, space: cs,
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.interpolationQuality = .high
        ctx.setFillColor(CGColor(red: 0.04, green: 0.035, blue: 0.03, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: 2400, height: 1560))
        for (k, (_, img)) in shots.enumerated() {
            let col = k % 2, row = k / 2
            ctx.draw(img, in: CGRect(x: col * 1200, y: (1 - row) * 780, width: 1200, height: 780))
        }
        writePNG(ctx.makeImage()!, "\(out)/sheet.png")
    }
}

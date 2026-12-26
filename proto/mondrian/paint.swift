import AppKit
import CoreGraphics

struct Sample { let owner: String; let rect: CGRect }

func snapshot() -> [Sample] {
    guard let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else { return [] }
    return list.compactMap { w in
        guard (w[kCGWindowLayer as String] as? Int) == 0,
              let b = w[kCGWindowBounds as String] as? [String: CGFloat],
              let owner = w[kCGWindowOwnerName as String] as? String else { return nil }
        let r = CGRect(x: b["X"] ?? 0, y: b["Y"] ?? 0, width: b["Width"] ?? 0, height: b["Height"] ?? 0)
        return r.width > 80 && r.height > 80 ? Sample(owner: owner, rect: r) : nil
    }
}

let samples = Int(CommandLine.arguments.dropFirst().first ?? "20") ?? 20
var all: [[Sample]] = []
for _ in 0..<samples { all.append(snapshot()); usleep(250_000) }

let screen = CGDisplayBounds(CGMainDisplayID())
let scale: CGFloat = 0.5
let W = Int(screen.width * scale), H = Int(screen.height * scale)
let ctx = CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
ctx.setFillColor(CGColor(red: 0.95, green: 0.93, blue: 0.88, alpha: 1)); ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
let palette: [CGColor] = [
    CGColor(red: 0.84, green: 0.16, blue: 0.13, alpha: 1), CGColor(red: 0.11, green: 0.27, blue: 0.62, alpha: 1),
    CGColor(red: 0.96, green: 0.79, blue: 0.16, alpha: 1), CGColor(red: 0.1, green: 0.1, blue: 0.1, alpha: 1),
    CGColor(red: 0.95, green: 0.93, blue: 0.88, alpha: 1)]
var owners: [String] = []
for frame in all.reversed().prefix(1) {
    for s in frame.reversed() {
        if !owners.contains(s.owner) { owners.append(s.owner) }
        let c = palette[owners.firstIndex(of: s.owner)! % palette.count]
        let r = CGRect(x: s.rect.minX * scale, y: CGFloat(H) - s.rect.maxY * scale, width: s.rect.width * scale, height: s.rect.height * scale)
        ctx.setFillColor(c); ctx.fill(r)
        ctx.setStrokeColor(CGColor(red: 0.07, green: 0.07, blue: 0.07, alpha: 1)); ctx.setLineWidth(8); ctx.stroke(r)
    }
}
let img = ctx.makeImage()!
let rep = NSBitmapImageRep(cgImage: img)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "day.png"))
let counts = Set(all.map { $0.map { "\($0.owner)\($0.rect)" }.joined() }).count
print("frames=\(all.count) distinctLayouts=\(counts) windows=\(all.last?.count ?? 0) owners=\(owners.count)")

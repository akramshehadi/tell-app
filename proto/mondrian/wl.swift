import CoreGraphics
import Foundation
let opts: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
guard let list = CGWindowListCopyWindowInfo(opts, kCGNullWindowID) as? [[String: Any]] else { print("nil list"); exit(1) }
var normal = 0, withBounds = 0, withName = 0, owners = Set<String>()
for w in list {
    let layer = w[kCGWindowLayer as String] as? Int ?? -1
    if layer == 0 { normal += 1 }
    if w[kCGWindowBounds as String] != nil { withBounds += 1 }
    if let n = w[kCGWindowName as String] as? String, !n.isEmpty { withName += 1 }
    if let o = w[kCGWindowOwnerName as String] as? String { owners.insert(o) }
}
print("windows=\(list.count) layer0=\(normal) withBounds=\(withBounds) withTitle=\(withName) distinctOwners=\(owners.count)")
print("screenCapturePreflight=\(CGPreflightScreenCaptureAccess())")

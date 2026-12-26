import SwiftUI
import Foundation

func mine(_ r: Double, _ z: Double, _ t: Double) -> Double {
    let w0 = 2 * Double.pi / r
    let wd = w0 * (1 - z * z).squareRoot()
    return 1 - exp(-z * w0 * t) * (cos(wd * t) + (z * w0 / wd) * sin(wd * t))
}
let s = Spring(response: 0.35, dampingRatio: 0.8)
var worst = 0.0
for i in 0...120 {
    let t = Double(i) / 120
    let apple: Double = s.value(target: 1.0, initialVelocity: 0.0, time: t)
    worst = max(worst, abs(apple - mine(0.35, 0.8, t)))
}
print("spring(response 0.35, damping 0.8) max |Apple - formula| =", worst)
for (name, sp) in [("smooth", Spring.smooth), ("snappy", Spring.snappy), ("bouncy", Spring.bouncy)] {
    print(name, "response", sp.response, "dampingRatio", sp.dampingRatio, "settling", sp.settlingDuration)
}
let b = Spring(duration: 0.5, bounce: 0.3)
print("duration 0.5 bounce 0.3 -> response", b.response, "dampingRatio", b.dampingRatio)
print("easeInOut at 0.5 =", UnitCurve.easeInOut.value(at: 0.5), " bezier ease(.25,.1,.25,1) at 0.5 =", UnitCurve.bezier(startControlPoint: UnitPoint(x: 0.25, y: 0.1), endControlPoint: UnitPoint(x: 0.25, y: 1)).value(at: 0.5))

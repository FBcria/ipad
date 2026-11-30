import UIKit

enum Humanizer {
    /// Jitter sub-pixel: quebra a repetibilidade perfeita do HID sintético.
    static func jitter(_ p: CGPoint) -> CGPoint {
        CGPoint(x: p.x + .random(in: -0.6...0.6), y: p.y + .random(in: -0.6...0.6))
    }

    static func pressure() -> CGFloat { .random(in: 0.85...1.0) }

    static func downDelay() -> TimeInterval { .random(in: 0.003...0.009) }

    /// Leve ruído no vetor do analógico (dedo humano nunca vai reto).
    static func noise(_ v: CGVector) -> CGVector {
        let a = atan2(v.dy, v.dx) + .random(in: -0.035...0.035)
        let m = hypot(v.dx, v.dy) * .random(in: 0.97...1.0)
        return CGVector(dx: cos(a) * m, dy: sin(a) * m)
    }
}

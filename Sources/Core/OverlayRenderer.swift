import UIKit
import CoreText
import CoreVideo
import AVFoundation

/// Desenha HUD + marcadores + cursor direto num CVPixelBuffer 16:9.
final class OverlayRenderer {
    private let pool: CVPixelBufferPool
    private let format: CMVideoFormatDescription
    private let accent = UIColor(red: 0, green: 0.9, blue: 0.63, alpha: 1)
    private var fpsSamples: [CFTimeInterval] = []

    init?() {
        let attrs: [String: Any] = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: Int(Device.renderSize.width),
            kCVPixelBufferHeightKey as String: Int(Device.renderSize.height),
            kCVPixelBufferIOSurfacePropertiesKey as String: [:]
        ]
        var poolRef: CVPixelBufferPool?
        guard CVPixelBufferPoolCreate(nil, nil, attrs as CFDictionary, &poolRef) == kCVReturnSuccess,
              let poolRef else { return nil }
        pool = poolRef
        var fd: CMVideoFormatDescription?
        CMVideoFormatDescriptionCreateForImageBuffer(allocator: nil,
            imageBuffer: makeBuffer() ?? { fatalError() }(), formatDescriptionOut: &fd)
        guard let fd else { return nil }
        format = fd
    }

    private func makeBuffer() -> CVPixelBuffer? {
        var pb: CVPixelBuffer?
        CVPixelBufferPoolCreatePixelBuffer(nil, pool, &pb)
        return pb
    }

    func render() -> CMSampleBuffer? {
        guard let pb = makeBuffer() else { return nil }
        CVPixelBufferLockBaseAddress(pb, [])
        defer { CVPixelBufferUnlockBaseAddress(pb, []) }
        guard let base = CVPixelBufferGetBaseAddress(pb) else { return nil }

        let w = Device.renderSize.width
        let h = Device.renderSize.height
        guard let ctx = CGContext(data: base, width: Int(w), height: Int(h),
                                  bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(pb),
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue
                                            | CGBitmapInfo.byteOrder32Little.rawValue) else { return nil }

        ctx.translateBy(x: 0, y: h)
        ctx.scaleBy(x: 1, y: -1)
        ctx.setAllowsAntialiasing(true)

        let sx = w / Device.size.width
        let sy = h / Device.size.height
        let engine = MappingEngine.shared
        let profile = ProfileStore.shared.profile

        drawMarkers(ctx, profile: profile, sx: sx, sy: sy)
        if !engine.hideCursor() { drawCursor(ctx, at: engine.cursor, sx: sx, sy: sy) }
        drawHeader(ctx, w: w)

        var sb: CMSampleBuffer?
        var timing = CMSampleTimingInfo(duration: CMTime(value: 1, timescale: 60),
                                        presentationTimeStamp: CMClockGetTime(CMClockGetHostTimeClock()),
                                        decodeTimeStamp: .invalid)
        CMSampleBufferCreateReadyWithImageBuffer(allocator: nil, imageBuffer: pb,
            formatDescription: format, sampleTiming: &timing, sampleBufferOut: &sb)
        return sb
    }

    // MARK: - Desenho

    private func drawMarkers(_ ctx: CGContext, profile: Profile, sx: CGFloat, sy: CGFloat) {
        for m in profile.markers where m.type != .fps {
            let c = CGPoint(x: m.x * Device.size.width * sx, y: m.y * Device.size.height * sy)
            let r = m.radius * Device.size.width * sx
            ctx.setStrokeColor(accent.withAlphaComponent(0.9).cgColor)
            ctx.setLineWidth(2)
            ctx.strokeEllipse(in: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
            ctx.setFillColor(accent.withAlphaComponent(0.12).cgColor)
            ctx.fillEllipse(in: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
            let key = keyName(m.key)
            text(ctx, "\(m.label) · \(key)", at: CGPoint(x: c.x, y: c.y + 4), size: 11, color: .white, center: true)
        }
        if let fps = profile.markers.first(where: { $0.type == .fps }), MappingEngine.shared.fpsMode {
            let c = CGPoint(x: fps.x * Device.size.width * sx, y: fps.y * Device.size.height * sy)
            ctx.setStrokeColor(accent.withAlphaComponent(0.35).cgColor)
            ctx.setLineWidth(1.5)
            ctx.strokeEllipse(in: CGRect(x: c.x - 26, y: c.y - 26, width: 52, height: 52))
            text(ctx, "FPS", at: CGPoint(x: c.x, y: c.y + 4), size: 11, color: accent, center: true)
        }
    }

    private func drawCursor(_ ctx: CGContext, at p: CGPoint, sx: CGFloat, sy: CGFloat) {
        let c = CGPoint(x: p.x * sx, y: p.y * sy)
        ctx.setFillColor(UIColor(red: 0, green: 0.9, blue: 0.63, alpha: 0.95).cgColor)
        ctx.fillEllipse(in: CGRect(x: c.x - 5, y: c.y - 5, width: 10, height: 10))
        ctx.setStrokeColor(UIColor.white.cgColor)
        ctx.setLineWidth(1.5)
        ctx.strokeEllipse(in: CGRect(x: c.x - 5, y: c.y - 5, width: 10, height: 10))
    }

    private func drawHeader(_ ctx: CGContext, w: CGFloat) {
        let bar = CGRect(x: 0, y: 0, width: w, height: 26)
        ctx.setFillColor(UIColor(white: 0, alpha: 0.45).cgColor)
        ctx.fill(bar)
        let fps = currentFPS()
        let time = Self.clock.string(from: Date())
        text(ctx, "● FF EXTERNAL", at: CGPoint(x: 12, y: 17), size: 11, color: accent)
        text(ctx, "\(Int(fps)) FPS   \(time)", at: CGPoint(x: w / 2, y: 17), size: 11, color: .white, center: true)
        text(ctx, "com.dts.freefireth", at: CGPoint(x: w - 12, y: 17), size: 11, color: .white, right: true)
    }

    private func text(_ ctx: CGContext, _ s: String, at p: CGPoint, size: CGFloat,
                      color: UIColor, center: Bool = false, right: Bool = false) {
        let font = CTFontCreateWithName("Helvetica-Bold" as CFString, size, nil)
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font, .foregroundColor: color
        ]
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: attrs))
        let bounds = CTLineGetBoundsWithOptions(line, .useOpticalBounds)
        var x = p.x
        if center { x -= bounds.width / 2 }
        if right { x -= bounds.width }
        ctx.textPosition = CGPoint(x: x, y: p.y)
        CTLineDraw(line, ctx)
    }

    private func currentFPS() -> Double {
        let now = CACurrentMediaTime()
        fpsSamples.append(now)
        fpsSamples = fpsSamples.filter { now - $0 < 1.0 }
        return Double(fpsSamples.count)
    }

    private static let clock: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "HH:mm:ss"; return f
    }()

    private func keyName(_ k: Int) -> String {
        switch k {
        case -1: return "LMB"
        case -2: return "RMB"
        case -3: return "MMB"
        case 0x2C: return "SPACE"
        case 0xE1: return "SHIFT"
        case 0xE0: return "CTRL"
        default:
            if k >= 0x04 && k <= 0x1D {
                return String(UnicodeScalar(UInt8(65 + k - 0x04)))
            }
            if k >= 0x1E && k <= 0x26 { return String(k - 0x1D) }
            return "K\(k)"
        }
    }
}

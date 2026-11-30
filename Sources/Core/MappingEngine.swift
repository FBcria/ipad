import UIKit

/// Coração do mobilador. Mantém cursor, teclas e o conjunto de dedos
/// desejados; o TouchInjector aplica em coleção atômica.
final class MappingEngine {
    static let shared = MappingEngine()

    private(set) var cursor: CGPoint = .zero
    private var keys = Set<Int>()
    private var buttons = Set<Int>()
    private var profile = ProfileStore.shared.profile
    private let lock = NSLock()

    private(set) var fpsMode = false
    private var fpsAnchor: CGPoint = .zero
    private var fpsAccum: CGPoint = .zero
    private var tapTimers: [Int: DispatchWorkItem] = [:]

    var isRunning = false
    var onFrame: (() -> Void)?

    private init() {
        cursor = CGPoint(x: Device.size.width / 2, y: Device.size.height / 2)
        NotificationCenter.default.addObserver(forName: .profileChanged, object: nil, queue: .main) { [weak self] _ in
            self?.profile = ProfileStore.shared.profile
        }
        InputMonitor.shared.onMouseMove = { [weak self] dx, dy in self?.mouseMoved(dx, dy) }
        InputMonitor.shared.onMouseButton = { [weak self] b, p in self?.button(b, p) }
        InputMonitor.shared.onKey = { [weak self] k, p in self?.key(k, p) }
    }

    // MARK: - Loop

    private var timer: Timer?

    func start() {
        guard !isRunning else { return }
        isRunning = true
        cursor = CGPoint(x: Device.size.width / 2, y: Device.size.height / 2)
        let t = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    func stop() {
        isRunning = false
        timer?.invalidate(); timer = nil
        TouchInjector.shared.releaseAll()
        keys.removeAll(); buttons.removeAll(); fpsMode = false
    }

    private func tick() {
        guard isRunning else { return }
        lock.lock()
        let desired = desiredTouches()
        lock.unlock()
        TouchInjector.shared.apply(desired)
        onFrame?()
    }

    /// Monta o mapa dedo -> posição. Cada dedo tem ID fixo por origem
    /// (analógico 1, tiro 2, toques 10+), então nada se sobrepõe.
    private func desiredTouches() -> [Int: CGPoint] {
        var out: [Int: CGPoint] = [:]

        // Analógico por WASD
        var v = CGVector.zero
        if keys.contains(0x1A) { v.dx -= 1 }   // A
        if keys.contains(0x07) { v.dx += 1 }   // D
        if keys.contains(0x16) { v.dy -= 1 }   // W
        if keys.contains(0x14) { v.dy += 1 }   // S
        if v != .zero, let stick = profile.markers.first(where: { $0.type == .joystick }) {
            var n = CGVector(dx: v.dx, dy: v.dy)
            let m = hypot(n.dx, n.dy)
            n = CGVector(dx: n.dx / m, dy: n.dy / m)
            if profile.humanize { n = Humanizer.noise(n) }
            let r = stick.radius * Device.size.width
            out[1] = CGPoint(x: stick.center.x + n.dx * r, y: stick.center.y + n.dy * r)
        }

        // Segurar (botão esquerdo do mouse ou marcadores .hold)
        for m in profile.markers where m.type == .hold && buttons.contains(m.key) {
            out[2] = m.center
        }

        // Toques presos por tecla
        for (idx, m) in profile.markers.enumerated() where m.type == .tap && keys.contains(m.key) {
            out[10 + idx] = m.center
        }

        // FPS: drag relativo contínuo, cursor escondido
        if fpsMode, let fps = profile.markers.first(where: { $0.type == .fps }) {
            let r = fps.radius * Device.size.width
            var p = CGPoint(x: fps.center.x + fpsAccum.x, y: fps.center.y + fpsAccum.y)
            if hypot(fpsAccum.x, fpsAccum.y) > r {
                // Re-ancora para permitir swipe infinito
                fpsAnchor = fps.center
                fpsAccum = .zero
                p = fps.center
            }
            out[3] = p
        }

        return out
    }

    // MARK: - Eventos

    private func mouseMoved(_ dx: CGFloat, _ dy: CGFloat) {
        lock.lock(); defer { lock.unlock() }
        let s = profile.sensitivity * 1.35

        if fpsMode {
            fpsAccum.x += dx * s
            fpsAccum.y += dy * s
            return
        }

        let size = Device.size
        var p = CGPoint(x: cursor.x + dx * s, y: cursor.y + dy * s)
        p.x = min(max(p.x, 0), size.width)
        p.y = min(max(p.y, 0), size.height)
        cursor = p
    }

    private func button(_ b: Int, _ pressed: Bool) {
        lock.lock()
        if pressed { buttons.insert(b) } else { buttons.remove(b) }
        lock.unlock()

        // Clique esquerdo fora do modo FPS = toque real na posição do cursor
        guard b == -1, !fpsMode else { return }
        if pressed {
            lock.lock()
            let target = Humanizer.jitter(cursor)
            lock.unlock()
            DispatchQueue.main.asyncAfter(deadline: .now() + Humanizer.downDelay()) { [weak self] in
                guard let self, self.isRunning, !self.fpsMode else { return }
                TouchInjector.shared.apply([9: target])
            }
        } else {
            TouchInjector.shared.apply([:])
        }
    }

    private func key(_ k: Int, _ pressed: Bool) {
        lock.lock(); defer { lock.unlock() }

        if k == profile.fpsKey, pressed {
            fpsMode.toggle()
            if fpsMode {
                fpsAnchor = profile.markers.first(where: { $0.type == .fps })?.center ?? cursor
                fpsAccum = .zero
            }
            return
        }

        if pressed { keys.insert(k) } else { keys.remove(k) }
    }

    func hideCursor() -> Bool { fpsMode }
}

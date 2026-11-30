import UIKit

enum MarkerType: String, Codable, CaseIterable {
    case tap, hold, joystick, fps

    var title: String {
        switch self {
        case .tap: return "TOQUE"
        case .hold: return "SEGURAR"
        case .joystick: return "ANALÓGICO"
        case .fps: return "FPS"
        }
    }
}

struct Marker: Codable, Identifiable {
    var id = UUID()
    var type: MarkerType
    var key: Int          // HID usage; mouse: -1 esquerdo, -2 direito, -3 meio
    var label: String
    var x: CGFloat        // normalizado 0...1
    var y: CGFloat
    var radius: CGFloat   // normalizado em relação à largura

    var center: CGPoint {
        CGPoint(x: x * Device.size.width, y: y * Device.size.height)
    }
}

struct Profile: Codable {
    var markers: [Marker]
    var sensitivity: CGFloat
    var fpsKey: Int
    var jitter: Bool
    var humanize: Bool

    /// Layout base para iPhone 8 Plus (736x414 pt) em landscape.
    static var freeFireDefault: Profile {
        Profile(markers: [
            Marker(type: .joystick, key: 0x1A, label: "ANDAR", x: 0.106, y: 0.797, radius: 0.115),
            Marker(type: .hold,     key: -1,   label: "ATIRAR", x: 0.882, y: 0.724, radius: 0.070),
            Marker(type: .tap,      key: 0x14, label: "MIRA", x: 0.812, y: 0.800, radius: 0.055),
            Marker(type: .tap,      key: 0x2C, label: "PULO", x: 0.945, y: 0.640, radius: 0.050),
            Marker(type: .tap,      key: 0x1B, label: "AGACHAR", x: 0.945, y: 0.760, radius: 0.050),
            Marker(type: .tap,      key: 0x0D, label: "RECARREGAR", x: 0.760, y: 0.660, radius: 0.050),
            Marker(type: .tap,      key: 0x08, label: "MAPA", x: 0.900, y: 0.130, radius: 0.040),
            Marker(type: .fps,      key: 0,    label: "FPS", x: 0.500, y: 0.480, radius: 0.360)
        ], sensitivity: 1.0, fpsKey: 0x06, jitter: true, humanize: true)
    }
}

final class ProfileStore {
    static let shared = ProfileStore()
    private let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("profile.json")

    var profile: Profile {
        get {
            guard let d = try? Data(contentsOf: url),
                  let p = try? JSONDecoder().decode(Profile.self, from: d) else {
                return .freeFireDefault
            }
            return p
        }
        set {
            if let d = try? JSONEncoder().encode(newValue) { try? d.write(to: url) }
            NotificationCenter.default.post(name: .profileChanged, object: nil)
        }
    }
}

extension Notification.Name {
    static let profileChanged = Notification.Name("profileChanged")
}

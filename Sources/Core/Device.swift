import UIKit

enum Device {
    /// Espaço de coordenadas lógicas (points) do iPhone 8 Plus em landscape.
    static var size: CGSize {
        let b = UIScreen.main.bounds.size
        return CGSize(width: max(b.width, b.height), height: min(b.width, b.height))
    }

    static var scale: CGFloat { UIScreen.main.scale }
    static var nativeSize: CGSize { CGSize(width: size.width * scale, height: size.height * scale) }

    /// Resolução de render do PiP — 16:9 igual à tela, para o mapeamento
    /// normalizado ser 1:1 e o cursor não descolar.
    static let renderSize = CGSize(width: 1280, height: 720)
}

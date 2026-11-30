import UIKit

enum FreeFire {
    static let bundleID = "com.dts.freefireth"

    static var isRunning: Bool {
        SBSProcessIDForDisplayIdentifier(bundleID as CFString) > 0
    }

    static func launch() {
        if SBSLaunchApplicationWithIdentifier(bundleID as CFString, false) != 0 {
            // fallback público
            if let url = URL(string: "freefire://") {
                UIApplication.shared.open(url)
            }
        }
    }
}

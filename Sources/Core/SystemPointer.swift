import UIKit

/// Esconde o cursor do sistema para não haver dois cursores.
enum SystemPointer {
    private static var service: AnyObject? {
        guard let cls = NSClassFromString("BKSMousePointerService") as? NSObject.Type else { return nil }
        let sel = NSSelectorFromString("sharedInstance")
        guard cls.responds(to: sel) else { return nil }
        return cls.perform(sel)?.takeUnretainedValue() as AnyObject
    }

    static func hide(_ hidden: Bool) {
        guard let service else { return }
        for name in ["setPointerHidden:", "setHidden:", "_setPointerHidden:"] {
            let sel = NSSelectorFromString(name)
            if service.responds(to: sel) {
                _ = service.perform(sel, with: hidden ? 1 : 0)
                return
            }
        }
    }
}

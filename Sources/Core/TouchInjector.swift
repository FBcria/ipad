import UIKit

/// Injeção de toque real no sistema via HID. Precisa de `platform-application`.
final class TouchInjector {
    static let shared = TouchInjector()

    private var client: IOHIDEventSystemClientRef?
    private var liveFingers: [Int: CGPoint] = [:]
    private let lock = NSLock()

    private init() {
        client = IOHIDEventSystemClientCreateWithType(kCFAllocatorDefault, kIOHIDEventSystemClientTypeMonitor, nil)
        guard let c = client else { return }
        IOHIDEventSystemClientScheduleWithRunLoop(c, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
    }

    var isReady: Bool { client != nil }

    // MARK: - API

    /// Reconcilia o estado desejado com o estado real, num único evento
    /// de coleção (multi-touch atômico). É isso que impede o analógico e o
    /// botão de tiro de se atropelarem.
    func apply(_ desired: [Int: CGPoint]) {
        lock.lock(); defer { lock.unlock() }
        guard client != nil else { return }

        let toRemove = liveFingers.keys.filter { desired[$0] == nil }
        let toAdd = desired.keys.filter { liveFingers[$0] == nil }
        let toMove = desired.keys.filter { liveFingers[$0] != nil }

        if toRemove.isEmpty && toAdd.isEmpty && toMove.isEmpty { return }

        let collection = IOHIDEventCreateDigitizerEvent(
            kCFAllocatorDefault, mach_absolute_time(),
            UInt32(kIOHIDEventTypeDigitizer), 0, 0,
            UInt32(kIOHIDDigitizerEventPosition), 0,
            0, 0, 0, 0, 0, false, true, 0)
        IOHIDEventSetIntegerValue(collection, kIOHIDEventFieldDigitizerIsDisplayIntegrated, 1)
        IOHIDEventSetIntegerValue(collection, kIOHIDEventFieldDigitizerCollection, 1)

        for (id, p) in desired {
            let isNew = liveFingers[id] == nil
            let isLeaving = !toRemove.contains(id) ? false : true
            var mask = UInt32(kIOHIDDigitizerEventPosition)
            if isNew { mask |= UInt32(kIOHIDDigitizerEventRange) | UInt32(kIOHIDDigitizerEventTouch) | UInt32(kIOHIDDigitizerEventStart) }
            if isLeaving { mask |= UInt32(kIOHIDDigitizerEventRange) | UInt32(kIOHIDDigitizerEventTouch) }

            let native = CGPoint(x: p.x * Device.scale, y: p.y * Device.scale)
            let finger = IOHIDEventCreateDigitizerFingerEvent(
                kCFAllocatorDefault, mach_absolute_time(),
                UInt32(id), UInt32(id), mask, 0,
                IOHIDFloat(native.x), IOHIDFloat(native.y), 0,
                IOHIDFloat(Humanizer.pressure()), 0,
                !isLeaving, true, 0)
            IOHIDEventSetIntegerValue(finger, kIOHIDEventFieldDigitizerIsDisplayIntegrated, 1)
            IOHIDEventSetSenderID(finger, 0x0000000C00000000 | 0x80000000 | UInt64(id))
            IOHIDEventAppendEvent(collection, finger)
            liveFingers[id] = isLeaving ? nil : p
        }

        // Dedos saindo também precisam de evento final.
        for id in toRemove {
            guard let last = liveFingers[id] else { continue }
            let native = CGPoint(x: last.x * Device.scale, y: last.y * Device.scale)
            let finger = IOHIDEventCreateDigitizerFingerEvent(
                kCFAllocatorDefault, mach_absolute_time(),
                UInt32(id), UInt32(id),
                UInt32(kIOHIDDigitizerEventRange) | UInt32(kIOHIDDigitizerEventTouch),
                0, IOHIDFloat(native.x), IOHIDFloat(native.y), 0,
                IOHIDFloat(Humanizer.pressure()), 0, false, true, 0)
            IOHIDEventSetSenderID(finger, 0x0000000C00000000 | 0x80000000 | UInt64(id))
            IOHIDEventAppendEvent(collection, finger)
            liveFingers.removeValue(forKey: id)
        }

        IOHIDEventSetSenderID(collection, 0x0000000C00000000 | 0x80000000)
        IOHIDEventSystemClientDispatchEvent(client, collection)
    }

    func releaseAll() {
        lock.lock()
        for id in liveFingers.keys {
            guard let last = liveFingers[id] else { continue }
            let native = CGPoint(x: last.x * Device.scale, y: last.y * Device.scale)
            let f = IOHIDEventCreateDigitizerFingerEvent(
                kCFAllocatorDefault, mach_absolute_time(),
                UInt32(id), UInt32(id),
                UInt32(kIOHIDDigitizerEventRange) | UInt32(kIOHIDDigitizerEventTouch),
                0, IOHIDFloat(native.x), IOHIDFloat(native.y), 0, 1, 0, false, true, 0)
            IOHIDEventSetSenderID(f, 0x0000000C00000000 | 0x80000000 | UInt64(id))
            if let c = client { IOHIDEventSystemClientDispatchEvent(c, f) }
        }
        liveFingers.removeAll()
        lock.unlock()
    }
}

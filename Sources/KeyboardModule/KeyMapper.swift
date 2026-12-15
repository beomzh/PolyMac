import Foundation
import IOKit.hid
import IOKit.hidsystem
import PolyMacCore
import os

public struct Keyboard: Hashable, Identifiable, Sendable {
    /// 내장은 "builtin", 나머지는 "제조사:제품" 번호 — 다시 연결해도 같다
    public let id: String
    public let name: String

    public init(id: String, name: String) { self.id = id; self.name = name }
}

/// 연결된 키보드를 찾고 키 변경(UserKeyMapping, hidutil과 같은 방식)을 넣는다.
/// 장치를 열지 않아 누른 키는 볼 수 없고, 권한도 필요 없다. 재부팅하면 시스템이 변경을 버린다.
public enum KeyMapper {
    private static let logger = Logger(subsystem: "dev.polymac", category: "keyboard")
    private static func makeClient() -> IOHIDEventSystemClient { IOHIDEventSystemClientCreateSimpleClient(kCFAllocatorDefault) }
    private static let property = "UserKeyMapping" as CFString

    /// 서비스는 만든 클라이언트가 살아 있는 동안만 값을 받는다 (먼저 해제되면 설정이 거부됨) — 부르는 쪽이 클라이언트를 쥐고 있는다
    private static func services(_ client: IOHIDEventSystemClient) -> [(Keyboard, IOHIDServiceClient)] {
        let all = IOHIDEventSystemClientCopyServices(client) as? [IOHIDServiceClient] ?? []
        return all.filter { IOHIDServiceClientConformsTo($0, UInt32(kHIDPage_GenericDesktop), UInt32(kHIDUsage_GD_Keyboard)) != 0 }.map { service in
            func value(_ key: String) -> Any? { IOHIDServiceClientCopyProperty(service, key as CFString) }
            if (value("Built-In") as? NSNumber)?.boolValue == true {
                return (Keyboard(id: "builtin", name: L("내장 키보드", "Built-in keyboard")), service)
            }
            let vendor = (value(kIOHIDVendorIDKey) as? NSNumber)?.intValue ?? 0
            let product = (value(kIOHIDProductIDKey) as? NSNumber)?.intValue ?? 0
            let name = value(kIOHIDProductKey) as? String ?? "\(vendor):\(product)"
            return (Keyboard(id: "\(vendor):\(product)", name: name), service)
        }
    }

    /// Karabiner가 만드는 가상 키보드. 실제 키보드가 아니라서 목록에서 빼고, 건드리지도 않는다.
    private static func isKarabiner(_ keyboard: Keyboard) -> Bool { keyboard.name.hasPrefix("Karabiner") }

    /// 내장 먼저, 나머지는 이름순
    public static func keyboards() -> [Keyboard] {
        let client = makeClient()
        return Set(withExtendedLifetime(client) { services(client).map(\.0) }).filter { !isKarabiner($0) }
            .sorted { ($0.id == "builtin" ? 0 : 1, $0.name) < ($1.id == "builtin" ? 0 : 1, $1.name) }
    }

    /// Karabiner가 켜져 있으면 키보드 입력을 먼저 가져가 여기서 넣은 변경이 듣지 않을 수 있다
    public static var karabinerIsActive: Bool {
        let client = makeClient()
        return withExtendedLifetime(client) { services(client).contains { isKarabiner($0.0) } }
    }

    /// maps를 모든 연결된 키보드에 넣는다. 빈 값이면 PolyMac이 넣은 변경을 모두 되돌린다.
    @discardableResult
    static func apply(_ maps: [String: [HIDKey: HIDKey]], store: KeyMapStore) -> Bool {
        let inputSource = InputSourceKey.current() ?? .f17
        let old = store.applied
        let client = makeClient()
        defer { withExtendedLifetime(client) {} }
        let targets = services(client).filter { !isKarabiner($0.0) }.map { keyboard, service in
            (keyboard, service, KeyMapStore.effective(maps, keyboard: keyboard.id)
                .map { KeyPair(from: $0.key.usage, to: ($0.value == .inputSource ? inputSource : $0.value).usage) }
                .sorted { $0.from < $1.from })
        }
        let new = Set(targets.flatMap(\.2))
        guard !(old.isEmpty && new.isEmpty) else { return true }
        store.applied = old.union(new) // 넣다가 앱이 끝나도 다음에 되돌릴 수 있게 먼저 적는다
        var ok = true
        for (keyboard, service, pairs) in targets {
            let current = (IOHIDServiceClientCopyProperty(service, property) as? [[String: Any]] ?? []).compactMap(KeyPair.init(property:))
            let next = KeyPair.merged(current: current, ours: old, new: pairs)
            guard Set(next) != Set(current) else { continue }
            let done = IOHIDServiceClientSetProperty(service, property, next.map(\.property) as CFArray)
            if !done { ok = false }
            logger.notice("key map \(keyboard.id, privacy: .public): \(pairs.count) changes, ok=\(done)")
        }
        if ok { store.applied = new }
        return ok
    }
}

/// 키보드 연결·해제를 알려 준다 (장치를 열지 않음)
@MainActor
public final class KeyboardWatcher {
    private let manager = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
    private let onChange: @MainActor () -> Void

    public init(onChange: @escaping @MainActor () -> Void) {
        self.onChange = onChange
        IOHIDManagerSetDeviceMatching(manager, [kIOHIDDeviceUsagePageKey: kHIDPage_GenericDesktop,
                                                kIOHIDDeviceUsageKey: kHIDUsage_GD_Keyboard] as CFDictionary)
        let callback: IOHIDDeviceCallback = { context, _, _, _ in
            guard let context else { return }
            let watcher = Unmanaged<KeyboardWatcher>.fromOpaque(context).takeUnretainedValue()
            MainActor.assumeIsolated { watcher.onChange() } // 메인 런루프에서 불린다
        }
        let context = Unmanaged.passUnretained(self).toOpaque()
        IOHIDManagerRegisterDeviceMatchingCallback(manager, callback, context)
        IOHIDManagerRegisterDeviceRemovalCallback(manager, callback, context)
        IOHIDManagerScheduleWithRunLoop(manager, CFRunLoopGetMain(), CFRunLoopMode.commonModes.rawValue)
    }

    /// 버리기 전에 반드시 부른다 — 콜백이 이 객체를 가리킨다
    public func stop() {
        IOHIDManagerRegisterDeviceMatchingCallback(manager, nil, nil)
        IOHIDManagerRegisterDeviceRemovalCallback(manager, nil, nil)
        IOHIDManagerUnscheduleFromRunLoop(manager, CFRunLoopGetMain(), CFRunLoopMode.commonModes.rawValue)
    }
}

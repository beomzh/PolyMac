import Foundation

/// 키보드별 키 변경 저장 (UserDefaults). 바뀌면 changed 알림을 보내고, 켜져 있는 모듈이 바로 적용한다.
public struct KeyMapStore {
    /// "모든 키보드"에 적용하는 변경
    public static let allKeyboards = "all"
    public static let changed = Notification.Name("dev.polymac.keyMapChanged")
    static let mapsKey = "keyboard.maps"
    static let namesKey = "keyboard.names"
    static let appliedKey = "keyboard.applied"

    private let defaults: UserDefaults
    public init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    /// 키보드 id → (원래 키 → 바뀐 키)
    public var maps: [String: [HIDKey: HIDKey]] {
        let raw = defaults.dictionary(forKey: Self.mapsKey) as? [String: [String: String]] ?? [:]
        return raw.mapValues { map in
            var result: [HIDKey: HIDKey] = [:]
            for (from, to) in map {
                if let from = UInt64(from), let to = UInt64(to) { result[HIDKey(usage: from)] = HIDKey(usage: to) }
            }
            return result
        }
    }

    /// to가 nil이면 이 키보드의 변경을 지운다. 특정 키보드에서 원래 키로 두려면 자기 자신으로 저장한다
    /// — 그래야 "모든 키보드" 변경을 그 키보드에서만 뺄 수 있다.
    public func set(_ from: HIDKey, to: HIDKey?, keyboard: String) {
        var all = maps
        all[keyboard, default: [:]][from] = to
        if keyboard == Self.allKeyboards, to == from { all[keyboard]?[from] = nil }
        save(all)
    }

    public func reset(keyboard: String) {
        var all = maps
        all[keyboard] = nil
        save(all)
    }

    private func save(_ maps: [String: [HIDKey: HIDKey]]) {
        let raw = maps.filter { !$0.value.isEmpty }.mapValues { map in
            Dictionary(uniqueKeysWithValues: map.map { (String($0.key.usage), String($0.value.usage)) })
        }
        defaults.set(raw, forKey: Self.mapsKey)
        NotificationCenter.default.post(name: Self.changed, object: nil)
    }

    /// 이 키보드에 실제로 적용할 변경: 모든 키보드 변경 위에 그 키보드 변경을 덮는다. 자기 자신으로 가는 것은 뺀다.
    public func effective(keyboard: String) -> [HIDKey: HIDKey] {
        Self.effective(maps, keyboard: keyboard)
    }

    static func effective(_ maps: [String: [HIDKey: HIDKey]], keyboard: String) -> [HIDKey: HIDKey] {
        var result = maps[allKeyboards] ?? [:]
        if keyboard != allKeyboards { result.merge(maps[keyboard] ?? [:]) { $1 } }
        return result.filter { $0.key != $0.value }
    }

    /// 연결이 끊긴 키보드도 이름으로 보이게
    public var names: [String: String] { defaults.dictionary(forKey: Self.namesKey) as? [String: String] ?? [:] }
    public func remember(_ keyboards: [Keyboard]) {
        var known = names
        keyboards.forEach { known[$0.id] = $0.name }
        if known != names { defaults.set(known, forKey: Self.namesKey) }
    }

    /// PolyMac이 시스템에 넣은 변경 — 되돌릴 때 다른 도구(hidutil 등)가 넣은 것은 남기려고 기록한다
    var applied: Set<KeyPair> {
        get { Set((defaults.stringArray(forKey: Self.appliedKey) ?? []).compactMap(KeyPair.init(storage:))) }
        nonmutating set { defaults.set(newValue.map(\.storage).sorted(), forKey: Self.appliedKey) }
    }
}

/// 시스템에 넣는 변경 하나
struct KeyPair: Hashable {
    let from: UInt64, to: UInt64
    init(from: UInt64, to: UInt64) { self.from = from; self.to = to }

    var storage: String { "\(from):\(to)" }
    init?(storage: String) {
        let parts = storage.split(separator: ":").compactMap { UInt64($0) }
        guard parts.count == 2 else { return nil }
        self.init(from: parts[0], to: parts[1])
    }

    static let fromKey = "HIDKeyboardModifierMappingSrc", toKey = "HIDKeyboardModifierMappingDst"
    var property: [String: Any] { [Self.fromKey: from, Self.toKey: to] }
    init?(property: [String: Any]) {
        guard let from = property[Self.fromKey] as? NSNumber, let to = property[Self.toKey] as? NSNumber else { return nil }
        self.init(from: from.uint64Value, to: to.uint64Value)
    }

    /// 지금 시스템 값에서 예전에 PolyMac이 넣은 것만 빼고 새 변경을 넣는다
    static func merged(current: [KeyPair], ours old: Set<KeyPair>, new: [KeyPair]) -> [KeyPair] {
        let replaced = Set(new.map(\.from))
        return current.filter { !old.contains($0) && !replaced.contains($0.from) } + new
    }
}

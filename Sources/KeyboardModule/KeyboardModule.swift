import AppKit
import PolyMacCore

/// 키 하나를 다른 키로 바꾼다 (예: Caps Lock → 한/영 전환). 켜져 있는 동안만 적용하고, 끄거나 앱을 종료하면 되돌린다.
@MainActor
public final class KeyboardModule: PolyMacModule {
    public static let descriptor = ModuleDescriptor(
        id: "keyboard",
        displayName: ("키 변경", "Key Remapping"),
        summary: ("키보드별로 키를 다른 키로 바꾸기 (예: Caps Lock → 한/영 전환)", "Change keys per keyboard, such as Caps Lock to switch input source"),
        permissions: [],
        enabledByDefault: false
    )

    private let context: ModuleContext
    private let store = KeyMapStore()
    private var watcher: KeyboardWatcher?
    private var observers: [(NotificationCenter, NSObjectProtocol)] = []
    private var pending: [DispatchWorkItem] = []

    public init(context: ModuleContext) { self.context = context }

    public func activate() throws {
        apply()
        watcher = KeyboardWatcher { [weak self] in self?.applySoon() }
        observe(.default, KeyMapStore.changed) { $0.apply() }
        observe(NSWorkspace.shared.notificationCenter, NSWorkspace.didWakeNotification) { $0.applySoon() }
        observe(.default, NSApplication.willTerminateNotification) { $0.restore() }
    }

    public func deactivate() {
        pending.forEach { $0.cancel() }
        pending = []
        watcher?.stop()
        watcher = nil
        observers.forEach { $0.0.removeObserver($0.1) }
        observers = []
        restore()
    }

    public func menuItems() -> [NSMenuItem] {
        let item = NSMenuItem(title: L("키 변경 설정…", "Key Remapping Settings…"), action: #selector(openSettings), keyEquivalent: "")
        item.target = self
        return [item]
    }

    @objc private func openSettings() { context.openSettings(tab: "keyboard") }

    private func observe(_ center: NotificationCenter, _ name: Notification.Name, _ action: @escaping @MainActor (KeyboardModule) -> Void) {
        let token = center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { if let self { action(self) } }
        }
        observers.append((center, token))
    }

    /// 방금 연결된 키보드는 조금 뒤에야 변경을 받는다 — 두 번 나눠 넣는다 (이미 들어가 있으면 아무 일도 하지 않음)
    private func applySoon() {
        pending.forEach { $0.cancel() }
        pending = [0.5, 3].map { delay in
            let work = DispatchWorkItem { [weak self] in MainActor.assumeIsolated { self?.apply() } }
            DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
            return work
        }
    }

    private func apply() {
        if !KeyMapper.apply(store.maps, store: store) { context.logger.error("key map was not accepted by every keyboard") }
    }

    private func restore() { KeyMapper.apply([:], store: store) }
}

import AppKit
import KeyboardModule
import PolyMacCore
import SwiftUI

/// 키보드 탭의 상태. 저장은 KeyMapStore, 적용은 켜져 있는 KeyboardModule이 한다.
@MainActor
private final class KeyboardPaneModel: ObservableObject {
    @Published private(set) var keyboards: [Keyboard] = []
    @Published private(set) var maps: [String: [HIDKey: HIDKey]] = [:]
    @Published private(set) var karabiner = false
    @Published private(set) var inputSourceKey: HIDKey?
    @Published var keyboard = KeyMapStore.allKeyboards
    @Published var selected: HIDKey?

    private let store = KeyMapStore()
    private var watcher: KeyboardWatcher?
    private var activation: NSObjectProtocol?

    func start() {
        guard watcher == nil else { return }
        refresh()
        watcher = KeyboardWatcher { [weak self] in self?.refresh() }
        // 시스템 설정에서 단축키를 바꾸고 돌아왔을 때
        activation = NotificationCenter.default.addObserver(forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
    }

    func stop() {
        watcher?.stop()
        watcher = nil
        if let activation { NotificationCenter.default.removeObserver(activation) }
        activation = nil
    }

    private func refresh() {
        let connected = KeyMapper.keyboards()
        store.remember(connected)
        maps = store.maps
        // 변경을 저장해 둔 키보드는 연결이 끊겨도 목록에 남긴다
        let away = maps.keys.filter { id in id != KeyMapStore.allKeyboards && !connected.contains { $0.id == id } }.sorted()
            .map { Keyboard(id: $0, name: (store.names[$0] ?? $0) + L(" (연결 안 됨)", " (not connected)")) }
        keyboards = connected + away
        if keyboard != KeyMapStore.allKeyboards, !keyboards.contains(where: { $0.id == keyboard }) { keyboard = KeyMapStore.allKeyboards }
        karabiner = KeyMapper.karabinerIsActive
        inputSourceKey = InputSourceKey.current()
    }

    /// 지금 고른 키보드에서 이 키가 바뀌어 나오는 키
    func target(_ key: HIDKey) -> HIDKey? { store.effective(keyboard: keyboard)[key] }
    var changes: [HIDKey: HIDKey] { store.effective(keyboard: keyboard) }
    var hasOwnChanges: Bool { maps[keyboard]?.isEmpty == false }

    func set(_ key: HIDKey, to target: HIDKey) {
        store.set(key, to: target, keyboard: keyboard)
        maps = store.maps
    }

    /// 원래 키로. 모든 키보드 변경이 걸려 있으면 이 키보드만 예외로 둔다.
    func restore(_ key: HIDKey) {
        let inherited = keyboard != KeyMapStore.allKeyboards && maps[KeyMapStore.allKeyboards]?[key] != nil
        store.set(key, to: inherited ? key : nil, keyboard: keyboard)
        maps = store.maps
    }

    func resetAll() {
        store.reset(keyboard: keyboard)
        maps = store.maps
    }
}

struct KeyboardPane: View {
    @ObservedObject var settings: SettingsModel
    @StateObject private var model = KeyboardPaneModel()
    @State private var typedSource = ""
    @State private var typedTarget = ""
    @State private var sourceUnknown = false
    @State private var targetUnknown = false

    private var isOn: Bool { settings.active.contains(KeyboardModule.descriptor.id) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Toggle(L("키 변경 사용", "Use key remapping"), isOn: Binding(get: { isOn }, set: { settings.setEnabled(KeyboardModule.descriptor.id, $0) }))
                        .toggleStyle(.switch)
                    Spacer()
                    Picker(L("키보드", "Keyboard"), selection: $model.keyboard) {
                        Text(L("모든 키보드", "All keyboards")).tag(KeyMapStore.allKeyboards)
                        ForEach(model.keyboards) { Text($0.name).tag($0.id) }
                    }
                    .fixedSize()
                }
                if model.karabiner {
                    note(L("Karabiner가 켜져 있습니다. 키 입력을 먼저 가져가서 여기서 바꾼 키가 동작하지 않을 수 있으니, 함께 쓰지 말고 Karabiner를 종료하세요.",
                           "Karabiner is running. It takes key input first, so changes made here may not work. Quit Karabiner instead of using both."))
                }
                MacBookKeyboard(target: model.target, selected: model.selected) { key in
                    model.selected = key
                    clearTyped()
                }
                otherKeys
                Divider()
                editor
                if model.changes.values.contains(.inputSource), model.inputSourceKey == nil { inputSourceHelp }
                footer
            }
            .padding(20)
        }
        .onAppear { model.start() }
        .onDisappear { model.stop() }
    }

    private func clearTyped() {
        typedTarget = ""
        targetUnknown = false
        sourceUnknown = false
    }

    private func note(_ text: String) -> some View {
        Label(text, systemImage: "exclamationmark.triangle").font(.callout).foregroundStyle(.orange)
            .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: 그림에 없는 키

    private var otherKeys: some View {
        HStack(spacing: 8) {
            Text(L("그림에 없는 키", "Key not shown")).foregroundStyle(.secondary)
            TextField(L("예: F17, Home, 0x6C", "e.g. F17, Home, 0x6C"), text: $typedSource)
                .textFieldStyle(.roundedBorder).frame(width: 160)
                .onSubmit(selectTyped)
            Button(L("고르기", "Select"), action: selectTyped).disabled(typedSource.isEmpty)
            if sourceUnknown { unknownKey }
            let extra = Set(model.changes.keys).union(model.selected.map { [$0] } ?? []).subtracting(MacBookLayout.keys)
            ForEach(extra.sorted { $0.usage < $1.usage }) { key in
                Button {
                    model.selected = key
                    clearTyped()
                } label: {
                    Text(model.target(key).map { "\(key.title) → \($0.title)" } ?? key.title)
                }
                .tint(model.selected == key ? .accentColor : nil)
                .buttonStyle(.bordered)
            }
            Spacer(minLength: 0)
        }
    }

    private var unknownKey: some View {
        Text(L("모르는 키 이름입니다", "Unknown key name")).font(.caption).foregroundStyle(.orange)
    }

    private func selectTyped() {
        // 한/영 전환은 동작이라 바꿀 키로는 고를 수 없다
        guard let key = KeyCatalog.find(typedSource), key != .inputSource else { sourceUnknown = true; return }
        clearTyped()
        typedSource = ""
        model.selected = key
    }

    // MARK: 고른 키 바꾸기

    @ViewBuilder private var editor: some View {
        if let key = model.selected {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    Text(key.title).font(.title3.bold())
                    Image(systemName: "arrow.right").foregroundStyle(.secondary)
                    Menu(model.target(key)?.title ?? L("바꾸지 않음", "Unchanged")) { targets(for: key) }
                        .fixedSize()
                    Text(L("또는", "or")).foregroundStyle(.secondary)
                    TextField(L("직접 입력: F17", "Type a key: F17"), text: $typedTarget)
                        .textFieldStyle(.roundedBorder).frame(width: 150)
                        .onSubmit { applyTyped(key) }
                    Button(L("적용", "Apply")) { applyTyped(key) }.disabled(typedTarget.isEmpty)
                    if targetUnknown { unknownKey }
                    Spacer()
                    Button(L("원래대로", "Restore")) { model.restore(key) }.disabled(model.target(key) == nil)
                }
                if !isOn, model.target(key) != nil {
                    note(L("저장했습니다. 위의 \"키 변경 사용\"을 켜면 적용됩니다.", "Saved. Turn on \"Use key remapping\" above to apply it."))
                }
            }
        } else {
            Text(L("바꿀 키를 그림에서 클릭하세요.", "Click the key you want to change.")).foregroundStyle(.secondary)
        }
    }

    @ViewBuilder private func targets(for key: HIDKey) -> some View {
        choice(.inputSource, for: key)
        Divider()
        group(L("기능 키 (F1~F20)", "Function keys (F1–F20)"), KeyCatalog.functionKeys, for: key)
        group(L("수식 키", "Modifier keys"), KeyCatalog.modifiers, for: key)
        group(L("편집 키", "Editing keys"), KeyCatalog.editing, for: key)
        group(L("이동 키", "Navigation keys"), KeyCatalog.navigation, for: key)
        group(L("글자", "Letters"), KeyCatalog.letters, for: key)
        group(L("숫자", "Numbers"), KeyCatalog.digits, for: key)
        group(L("숫자 키패드", "Number pad"), KeyCatalog.keypad, for: key)
        group(L("기타", "Other"), KeyCatalog.others, for: key)
    }

    private func group(_ title: String, _ keys: [HIDKey], for key: HIDKey) -> some View {
        Menu(title) { ForEach(keys.filter { $0 != key }) { choice($0, for: key) } }
    }

    private func choice(_ target: HIDKey, for key: HIDKey) -> some View {
        Button(target.title) {
            model.set(key, to: target)
            clearTyped()
        }
    }

    private func applyTyped(_ key: HIDKey) {
        guard let target = KeyCatalog.find(typedTarget) else { targetUnknown = true; return }
        if target == key { model.restore(key) } else { model.set(key, to: target) }
        clearTyped()
    }

    // MARK: 안내

    private var inputSourceHelp: some View {
        VStack(alignment: .leading, spacing: 6) {
            note(L("한/영 전환에 쓸 F키가 macOS에 정해져 있지 않아 지금은 F17을 보냅니다. 시스템 설정 › 키보드 › 키보드 단축키 › 입력 소스에서 \"다음 입력 소스 선택\"을 켜고, 단축키 자리를 두 번 클릭한 뒤 바꾼 키를 누르세요.",
                   "macOS has no function key set for switching input sources, so F17 is sent for now. In System Settings › Keyboard › Keyboard Shortcuts › Input Sources, turn on \"Select next source in Input menu\", double-click its shortcut, then press the key you changed."))
            Button(L("키보드 설정 열기", "Open Keyboard Settings")) {
                if let url = URL(string: "x-apple.systempreferences:com.apple.Keyboard-Settings.extension") { NSWorkspace.shared.open(url) }
            }
        }
    }

    private var footer: some View {
        HStack(alignment: .top) {
            Text(L("바꾸면 바로 적용되고, 기능을 끄거나 PolyMac을 종료하면 원래 키로 돌아갑니다. 누른 키는 읽거나 저장하지 않습니다. 그림은 MacBook 모양이며, 다른 키보드에서도 같은 이름의 키에 적용됩니다.",
                   "Changes apply right away. Keys go back to normal when you turn this off or quit PolyMac. What you type is never read or stored. The picture is a MacBook keyboard; on other keyboards the change applies to the key with the same name."))
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            Spacer()
            Button(L("이 키보드 모두 원래대로", "Reset This Keyboard")) { model.resetAll() }.disabled(!model.hasOwnChanges)
        }
    }
}

/// MacBook 키보드 그림. 키를 클릭해 고르고, 바뀐 키는 새 이름을 강조색으로 보여 준다.
private struct MacBookKeyboard: View {
    let target: (HIDKey) -> HIDKey?
    let selected: HIDKey?
    let select: (HIDKey) -> Void

    private let gap = 5.0
    private let rowRatio = 0.86 // 글자 키의 세로 / 가로

    var body: some View {
        GeometryReader { area in
            let unit = area.size.width / MacBookLayout.columns
            let rowHeight = unit * rowRatio
            ZStack(alignment: .topLeading) {
                ForEach(MacBookLayout.caps) { cap in
                    keycap(cap)
                        .frame(width: cap.width * unit - gap, height: cap.height * rowHeight - (cap.height < 1 ? 1 : gap))
                        .offset(x: cap.x * unit + gap / 2,
                                y: (Double(cap.row) + cap.top) * rowHeight + (cap.height < 1 ? (cap.top == 0 ? 2 : -1) : gap / 2))
                }
            }
        }
        .aspectRatio(MacBookLayout.columns / (Double(MacBookLayout.rowCount) * rowRatio), contentMode: .fit)
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.primary.opacity(0.07)))
        .frame(maxWidth: 900)
    }

    private func keycap(_ cap: MacBookLayout.Cap) -> some View {
        let changed = cap.key.flatMap(target)
        let isSelected = cap.key != nil && cap.key == selected
        return Button { if let key = cap.key { select(key) } } label: {
            VStack(spacing: 1) {
                if let changed {
                    Text(cap.legend.isEmpty ? "space" : cap.legend).font(.system(size: 9)).foregroundStyle(.secondary)
                    Text(changed.title).font(.system(size: 11, weight: .semibold)).foregroundStyle(Color.accentColor)
                } else {
                    Text(cap.legend).font(.system(size: cap.legend.count > 2 ? 10 : 13))
                    if L10n.resolved == .ko, let jamo = MacBookLayout.hangul[cap.legend] {
                        Text(jamo).font(.system(size: 9)).foregroundStyle(.secondary)
                    }
                }
            }
            .lineLimit(1).minimumScaleFactor(0.6).padding(.horizontal, 2)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(RoundedRectangle(cornerRadius: 5).fill(Color(nsColor: .controlBackgroundColor)))
            .background(RoundedRectangle(cornerRadius: 5).fill(Color.black.opacity(0.25)).offset(y: 1))
            .overlay(RoundedRectangle(cornerRadius: 5)
                .strokeBorder(isSelected || changed != nil ? Color.accentColor : Color.primary.opacity(0.15), lineWidth: isSelected ? 2.5 : 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(cap.key == nil)
        .opacity(cap.key == nil ? 0.45 : 1)
        .accessibilityLabel(cap.key?.title ?? cap.legend)
        .accessibilityValue(changed?.title ?? "")
    }
}

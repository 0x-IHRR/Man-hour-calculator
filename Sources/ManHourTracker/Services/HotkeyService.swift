import Carbon
import Foundation
import Observation

enum ShortcutKey: String, CaseIterable, Codable, Identifiable, Sendable {
    case a, b, c, d, e, f, g, h, i, j, k, l, m
    case n, o, p, q, r, s, t, u, v, w, x, y, z

    var id: String { rawValue }

    var title: String {
        rawValue.uppercased()
    }

    var keyCode: UInt32 {
        switch self {
        case .a: UInt32(kVK_ANSI_A)
        case .b: UInt32(kVK_ANSI_B)
        case .c: UInt32(kVK_ANSI_C)
        case .d: UInt32(kVK_ANSI_D)
        case .e: UInt32(kVK_ANSI_E)
        case .f: UInt32(kVK_ANSI_F)
        case .g: UInt32(kVK_ANSI_G)
        case .h: UInt32(kVK_ANSI_H)
        case .i: UInt32(kVK_ANSI_I)
        case .j: UInt32(kVK_ANSI_J)
        case .k: UInt32(kVK_ANSI_K)
        case .l: UInt32(kVK_ANSI_L)
        case .m: UInt32(kVK_ANSI_M)
        case .n: UInt32(kVK_ANSI_N)
        case .o: UInt32(kVK_ANSI_O)
        case .p: UInt32(kVK_ANSI_P)
        case .q: UInt32(kVK_ANSI_Q)
        case .r: UInt32(kVK_ANSI_R)
        case .s: UInt32(kVK_ANSI_S)
        case .t: UInt32(kVK_ANSI_T)
        case .u: UInt32(kVK_ANSI_U)
        case .v: UInt32(kVK_ANSI_V)
        case .w: UInt32(kVK_ANSI_W)
        case .x: UInt32(kVK_ANSI_X)
        case .y: UInt32(kVK_ANSI_Y)
        case .z: UInt32(kVK_ANSI_Z)
        }
    }
}

struct KeyboardShortcut: Codable, Equatable, Sendable {
    var key: ShortcutKey
    var command: Bool
    var option: Bool
    var shift: Bool
    var control: Bool

    static let defaultToggle = KeyboardShortcut(
        key: .w,
        command: true,
        option: true,
        shift: true,
        control: false
    )

    var hasAnyModifier: Bool {
        command || option || shift || control
    }

    var carbonModifiers: UInt32 {
        var modifiers: UInt32 = 0
        if command { modifiers |= UInt32(cmdKey) }
        if option { modifiers |= UInt32(optionKey) }
        if shift { modifiers |= UInt32(shiftKey) }
        if control { modifiers |= UInt32(controlKey) }
        return modifiers
    }

    var displayText: String {
        let modifierText = [
            command ? "⌘" : nil,
            option ? "⌥" : nil,
            shift ? "⇧" : nil,
            control ? "⌃" : nil
        ]
        .compactMap { $0 }
        .joined()

        return modifierText + key.title
    }
}

protocol ShortcutStore {
    func load() -> KeyboardShortcut?
    func save(_ shortcut: KeyboardShortcut)
}

struct UserDefaultsShortcutStore: ShortcutStore {
    private let defaults: UserDefaults
    private let storageKey: String

    init(defaults: UserDefaults = .standard, storageKey: String = "man_hour_tracker.shortcut") {
        self.defaults = defaults
        self.storageKey = storageKey
    }

    func load() -> KeyboardShortcut? {
        guard let data = defaults.data(forKey: storageKey) else {
            return nil
        }

        return try? JSONDecoder().decode(KeyboardShortcut.self, from: data)
    }

    func save(_ shortcut: KeyboardShortcut) {
        guard let data = try? JSONEncoder().encode(shortcut) else {
            return
        }
        defaults.set(data, forKey: storageKey)
    }
}

enum HotkeyServiceError: LocalizedError {
    case missingModifier
    case registerFailed(OSStatus)

    var errorDescription: String? {
        switch self {
        case .missingModifier:
            return "快捷键至少需要一个修饰键。"
        case .registerFailed(let status):
            return "注册全局快捷键失败（OSStatus: \(status)）。"
        }
    }
}

@Observable
final class HotkeyService {
    private static let hotKeySignature: OSType = 0x4D485452
    private static let hotKeyID: UInt32 = 1

    private let onToggle: @Sendable () -> Void
    private let shortcutStore: any ShortcutStore

    private var hotKeyRef: EventHotKeyRef?
    private var eventHandlerRef: EventHandlerRef?

    var shortcut: KeyboardShortcut
    var lastErrorMessage: String?

    init(
        shortcutStore: any ShortcutStore = UserDefaultsShortcutStore(),
        onToggle: @escaping @Sendable () -> Void
    ) {
        self.shortcutStore = shortcutStore
        self.shortcut = shortcutStore.load() ?? .defaultToggle
        self.onToggle = onToggle
        installEventHandlerIfNeeded()
    }

    func registerToggleShortcut() {
        do {
            try register(shortcut)
            lastErrorMessage = nil
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    func updateShortcut(_ newShortcut: KeyboardShortcut) {
        guard newShortcut.hasAnyModifier else {
            lastErrorMessage = HotkeyServiceError.missingModifier.localizedDescription
            return
        }

        do {
            try register(newShortcut)
            shortcut = newShortcut
            shortcutStore.save(newShortcut)
            lastErrorMessage = nil
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    deinit {
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
        }
        if let eventHandlerRef {
            RemoveEventHandler(eventHandlerRef)
        }
    }

    private func installEventHandlerIfNeeded() {
        guard eventHandlerRef == nil else {
            return
        }

        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )

        let callback: EventHandlerUPP = { _, eventRef, userData in
            guard let eventRef, let userData else {
                return noErr
            }

            var hotKeyID = EventHotKeyID()
            GetEventParameter(
                eventRef,
                EventParamName(kEventParamDirectObject),
                EventParamType(typeEventHotKeyID),
                nil,
                MemoryLayout<EventHotKeyID>.size,
                nil,
                &hotKeyID
            )

            guard hotKeyID.signature == HotkeyService.hotKeySignature,
                  hotKeyID.id == HotkeyService.hotKeyID else {
                return noErr
            }

            let onToggle = Unmanaged<HotkeyService>.fromOpaque(userData).takeUnretainedValue().onToggle
            DispatchQueue.main.async(execute: onToggle)
            return noErr
        }

        InstallEventHandler(
            GetApplicationEventTarget(),
            callback,
            1,
            &eventType,
            UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque()),
            &eventHandlerRef
        )
    }

    private func register(_ shortcut: KeyboardShortcut) throws {
        guard shortcut.hasAnyModifier else {
            throw HotkeyServiceError.missingModifier
        }

        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
            self.hotKeyRef = nil
        }

        let hotKeyID = EventHotKeyID(
            signature: Self.hotKeySignature,
            id: Self.hotKeyID
        )

        let status = RegisterEventHotKey(
            shortcut.key.keyCode,
            shortcut.carbonModifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )

        guard status == noErr else {
            throw HotkeyServiceError.registerFailed(status)
        }
    }
}

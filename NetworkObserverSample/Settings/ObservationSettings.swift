import Observation
import Foundation

/// User-tunable gates for what gets logged and notified (Settings tab, frames 8–9).
/// Backed by the App Group `UserDefaults` so the widget suite sees the same store.
/// Persisted on change; loaded on init.
@MainActor
@Observable
final class ObservationSettings {

    enum NotifyEvent: String, CaseIterable, Identifiable, Codable {
        case connectivityLoss, interfaceChange, becameExpensive, ssidChange
        var id: String { rawValue }
        var title: String {
            switch self {
            case .connectivityLoss: "Connectivity loss"
            case .interfaceChange: "Interface change"
            case .becameExpensive: "Became expensive"
            case .ssidChange: "SSID change"
            }
        }
    }

    // OBSERVE EVENTS — gate which diffs become log entries.
    var observePathStatus = true { didSet { persist() } }
    var observeInterface = true { didSet { persist() } }
    var observeExpensiveConstrained = true { didSet { persist() } }
    var observeDNSIP = true { didSet { persist() } }
    /// Disabled until Location is authorized (toggling prompts).
    var observeSSID = false { didSet { persist() } }

    // NOTIFICATIONS
    var notificationsEnabled = false { didSet { persist() } }
    var notifyOn: Set<NotifyEvent> = [.connectivityLoss] { didSet { persist() } }

    /// Membership toggle for the "Notify on" multi-select (the view forwards taps).
    func toggleNotify(_ event: NotifyEvent) {
        if notifyOn.contains(event) {
            notifyOn.remove(event)
        } else {
            notifyOn.insert(event)
        }
    }
    var includeInterfaceName = true { didSet { persist() } }
    var includeExpensiveFlag = false { didSet { persist() } }
    var includeOnlineOffline = true { didSet { persist() } }
    var includeSSID = false { didSet { persist() } }

    private let store: UserDefaults

    init(store: UserDefaults? = UserDefaults(suiteName: SharedState.appGroupID)) {
        self.store = store ?? .standard
        load()
    }

    private func load() {
        func bool(_ key: String, _ fallback: Bool) -> Bool {
            store.object(forKey: key) == nil ? fallback : store.bool(forKey: key)
        }
        observePathStatus = bool("observePathStatus", true)
        observeInterface = bool("observeInterface", true)
        observeExpensiveConstrained = bool("observeExpensiveConstrained", true)
        observeDNSIP = bool("observeDNSIP", true)
        observeSSID = bool("observeSSID", false)
        notificationsEnabled = bool("notificationsEnabled", false)
        includeInterfaceName = bool("includeInterfaceName", true)
        includeExpensiveFlag = bool("includeExpensiveFlag", false)
        includeOnlineOffline = bool("includeOnlineOffline", true)
        includeSSID = bool("includeSSID", false)
        if let raw = store.stringArray(forKey: "notifyOn") {
            notifyOn = Set(raw.compactMap(NotifyEvent.init))
        }
    }

    private func persist() {
        store.set(observePathStatus, forKey: "observePathStatus")
        store.set(observeInterface, forKey: "observeInterface")
        store.set(observeExpensiveConstrained, forKey: "observeExpensiveConstrained")
        store.set(observeDNSIP, forKey: "observeDNSIP")
        store.set(observeSSID, forKey: "observeSSID")
        store.set(notificationsEnabled, forKey: "notificationsEnabled")
        store.set(includeInterfaceName, forKey: "includeInterfaceName")
        store.set(includeExpensiveFlag, forKey: "includeExpensiveFlag")
        store.set(includeOnlineOffline, forKey: "includeOnlineOffline")
        store.set(includeSSID, forKey: "includeSSID")
        store.set(Array(notifyOn.map(\.rawValue)), forKey: "notifyOn")
    }
}

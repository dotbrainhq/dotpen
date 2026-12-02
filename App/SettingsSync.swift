import AppKit
import DotPenRender

/// Keeps a few settings the same on every Mac signed in to the same Apple Account, through iCloud key-value
/// storage. Builds without the iCloud entitlement (Debug) keep them on this Mac only.
///
/// Only preferences sync. Folders, pins, read state and comments point at paths that differ between Macs.
@MainActor
final class SettingsSync {
    static let shared = SettingsSync()

    /// Each synced key, with the defaults it lives in here.
    private let keys: [(key: String, defaults: UserDefaults)] = [
        (SharedSettings.readingOptionsKey, SharedSettings.defaults),
        ("fileSort", .standard),
        ("showTitles", .standard),
        ("sendIncludesChanges", .standard),
        ("sendResolves", .standard),
    ]
    private let cloud = NSUbiquitousKeyValueStore.default
    private var observers: [NSObjectProtocol] = []
    /// Set while cloud values are written here, so those writes aren't sent straight back.
    private var applying = false

    func start() {
        guard observers.isEmpty else { return }
        let center = NotificationCenter.default
        observers.append(center.addObserver(forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification, object: cloud, queue: .main) { [weak self] note in
            let changed = note.userInfo?[NSUbiquitousKeyValueStoreChangedKeysKey] as? [String]
            MainActor.assumeIsolated { self?.pull(changed) }
        })
        var stores: [UserDefaults] = []
        for (_, defaults) in keys where !stores.contains(where: { $0 === defaults }) { stores.append(defaults) }
        for defaults in stores {
            observers.append(center.addObserver(forName: UserDefaults.didChangeNotification, object: defaults, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.push() }
            })
        }
        cloud.synchronize()
        // What another Mac already saved wins; anything iCloud doesn't have yet goes up from here.
        pull(nil)
        push()
    }

    /// Writes cloud values into this Mac's settings.
    private func pull(_ changed: [String]?) {
        applying = true
        defer { applying = false }
        for (key, defaults) in keys where changed?.contains(key) ?? true {
            guard let value = cloud.object(forKey: key) else { continue }
            if !Self.same(defaults.object(forKey: key), value) { defaults.set(value, forKey: key) }
        }
    }

    /// Sends this Mac's settings that differ from iCloud's.
    private func push() {
        guard !applying else { return }
        for (key, defaults) in keys {
            guard let value = defaults.object(forKey: key) else { continue }
            if !Self.same(cloud.object(forKey: key), value) { cloud.set(value, forKey: key) }
        }
    }

    private static func same(_ a: Any?, _ b: Any?) -> Bool {
        switch (a, b) {
        case (nil, nil): true
        case let (a as NSObject, b as NSObject): a.isEqual(b)
        default: false
        }
    }
}

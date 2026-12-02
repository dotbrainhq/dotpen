import Foundation
import Security

/// Settings the app and its Quick Look extension both read, kept in the App Group they share.
public enum SharedSettings {
    /// A team-prefixed group, which macOS allows without registering it in the developer portal.
    public static let groupID = "26S9FDY3J2.app.dotpen"
    public static let readingOptionsKey = "readingOptions"

    /// The group's defaults when this build has the App Group, otherwise the app's own. Debug builds are ad hoc
    /// signed without the group, so there the reader keeps its options and Quick Look shows the defaults.
    /// UserDefaults is thread-safe, though not marked Sendable.
    public nonisolated(unsafe) static let defaults: UserDefaults = {
        // On macOS the container URL comes back even without the entitlement, so check the signature instead.
        guard hasGroupEntitlement, let group = UserDefaults(suiteName: groupID) else { return .standard }
        return group
    }()

    private static var hasGroupEntitlement: Bool {
        guard let task = SecTaskCreateFromSelf(nil),
              let groups = SecTaskCopyValueForEntitlement(task, "com.apple.security.application-groups" as CFString, nil) as? [String]
        else { return false }
        return groups.contains(groupID)
    }

    public static var readingOptions: ReadingOptions {
        defaults.string(forKey: readingOptionsKey).flatMap(ReadingOptions.init(rawValue:)) ?? ReadingOptions()
    }

    /// Moves reading options saved before the App Group existed into it, once.
    public static func migrate() {
        guard defaults !== UserDefaults.standard, defaults.string(forKey: readingOptionsKey) == nil,
              let old = UserDefaults.standard.string(forKey: readingOptionsKey) else { return }
        defaults.set(old, forKey: readingOptionsKey)
        UserDefaults.standard.removeObject(forKey: readingOptionsKey)
    }
}

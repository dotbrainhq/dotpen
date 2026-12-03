import SwiftUI
#if !APPSTORE
import Sparkle
#endif

/// Updates for the copy downloaded from dotpen.app. Sparkle checks the feed, verifies the download with
/// Dotbrain's key and installs it. The Mac App Store updates its own copy, so that build leaves Sparkle out.
@MainActor
@Observable
final class AppUpdates {
    static let shared = AppUpdates()

    /// False in Debug and App Store builds, which have no feed: they show nothing about updates.
    private(set) var isAvailable = false
    private(set) var canCheck = false

    #if !APPSTORE
    private var controller: SPUStandardUpdaterController?
    private var observation: NSKeyValueObservation?
    #endif

    func start() {
        #if !APPSTORE
        guard controller == nil,
              let feed = Bundle.main.object(forInfoDictionaryKey: "SUFeedURL") as? String, !feed.isEmpty,
              let key = Bundle.main.object(forInfoDictionaryKey: "SUPublicEDKey") as? String, !key.isEmpty
        else { return }
        let controller = SPUStandardUpdaterController(startingUpdater: false, updaterDelegate: nil, userDriverDelegate: nil)
        // Sparkle reads a feed address from the app's defaults before Info.plist's. dotPen's feed is fixed, so a
        // leftover address there would only send update checks somewhere else.
        controller.updater.clearFeedURLFromUserDefaults()
        controller.startUpdater()
        self.controller = controller
        isAvailable = true
        observation = controller.updater.observe(\.canCheckForUpdates, options: [.initial, .new]) { updater, _ in
            let canCheck = updater.canCheckForUpdates
            Task { @MainActor in AppUpdates.shared.canCheck = canCheck }
        }
        #endif
    }

    func checkForUpdates() {
        #if !APPSTORE
        controller?.checkForUpdates(nil)
        #endif
    }
}

/// Check for Updates… under About dotPen, in builds that have a feed.
struct UpdateCommands: Commands {
    @State private var updates = AppUpdates.shared

    var body: some Commands {
        CommandGroup(after: .appInfo) {
            if updates.isAvailable {
                Button("Check for Updates…") { updates.checkForUpdates() }
                    .disabled(!updates.canCheck)
            }
        }
    }
}

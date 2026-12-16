import Foundation

/// Single source of truth for identifiers shared by the app and both
/// extensions. These MUST match App Store Connect / the Apple Developer
/// portal exactly — see README "Identifiers" table.
enum AppGroup {
    /// App Group container shared by app + Safari extension + Share extension.
    static let identifier = "group.com.plottwist.app"

    static let appBundleID = "com.plottwist.app"
    static let safariExtensionBundleID = "com.plottwist.app.safari-extension"
    static let shareExtensionBundleID = "com.plottwist.app.share-extension"

    /// Shared defaults: the app mirrors its StoreKit entitlement here so the
    /// extensions (which don't run StoreKit) can enforce the free-tier gate.
    static var defaults: UserDefaults? {
        UserDefaults(suiteName: identifier)
    }

    static let isProDefaultsKey = "plotTwist.isPro"

    /// Root of the shared container. Falls back to the app's own Documents
    /// directory if the App Group capability is missing (e.g. a signing
    /// setup mistake) so the app still launches instead of crashing —
    /// but extensions would then write to a different place, so a missing
    /// container is a setup bug to fix, not a supported mode.
    static var containerURL: URL {
        if let url = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: identifier
        ) {
            return url
        }
        return FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    static var libraryDirectoryURL: URL {
        containerURL.appendingPathComponent("Library", isDirectory: true)
    }

    static var imagesDirectoryURL: URL {
        libraryDirectoryURL.appendingPathComponent("Images", isDirectory: true)
    }

    static var indexFileURL: URL {
        libraryDirectoryURL.appendingPathComponent("index.json")
    }
}

/// App-wide plan limits. Single source of truth for the free/paid gate.
enum Plan {
    /// Free tier: first 5 saved screenshots, full feature set.
    /// Attempting to store a 6th triggers the paywall in the app;
    /// extensions refuse the save and direct the user to the app.
    static let freeTierMaxSaves = 5
}

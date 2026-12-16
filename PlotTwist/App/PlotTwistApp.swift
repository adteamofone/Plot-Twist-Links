import SwiftUI

@main
struct PlotTwistApp: App {
    @StateObject private var store = StoreManager.shared
    @StateObject private var library = LibraryViewModel()

    var body: some Scene {
        WindowGroup {
            LibraryView()
                .environmentObject(store)
                .environmentObject(library)
        }
    }
}

/// Observable wrapper over the shared file-based LibraryStore.
/// Reloads whenever the store changes (including writes from the
/// extensions while the app was backgrounded — see LibraryView's
/// scenePhase handling).
@MainActor
final class LibraryViewModel: ObservableObject {
    @Published private(set) var items: [SavedScreenshot] = []

    init() {
        reload()
        NotificationCenter.default.addObserver(
            forName: LibraryStore.didChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.reload() }
        }
    }

    func reload() {
        items = LibraryStore.shared.loadAll()
    }

    var domains: [String] {
        Array(Set(items.map(\.domain))).sorted()
    }

    func delete(_ item: SavedScreenshot) {
        LibraryStore.shared.delete(item)
        reload()
    }

    func toggleFavorite(_ item: SavedScreenshot) {
        LibraryStore.shared.setFavorite(!item.isFavorite, for: item)
        reload()
    }
}

import Foundation

enum LibraryError: Error, LocalizedError {
    /// Free-tier limit reached and the user has no Pro entitlement.
    case freeLimitReached
    case writeFailed(String)

    var errorDescription: String? {
        switch self {
        case .freeLimitReached:
            return "You've saved your \(Plan.freeTierMaxSaves) free screenshots. Open Plot Twist to go unlimited."
        case .writeFailed(let detail):
            return "Couldn't save: \(detail)"
        }
    }
}

/// File-based library shared by the app and both extensions via the
/// App Group container:
///
///     Library/
///       index.json        — [SavedScreenshot], newest first
///       Images/<uuid>.jpg — screenshot images
///
/// Deliberately NOT SwiftData/Core Data: a JSON index + image files is
/// trivially safe to read/write from three separate processes, needs no
/// schema migration, and a corrupt index can be rebuilt from the images.
/// Writes are atomic (write-to-temp + rename via `.atomic`).
///
/// All access is serialized on a private queue. The app additionally
/// observes `LibraryStore.didChangeNotification` and reloads on
/// foreground, since extensions write while the app is backgrounded.
final class LibraryStore {
    static let shared = LibraryStore()

    static let didChangeNotification = Notification.Name("PlotTwistLibraryDidChange")

    private let queue = DispatchQueue(label: "com.plottwist.library", qos: .userInitiated)
    private let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        return e
    }()
    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    private init() {}

    // MARK: - Entitlement mirror (written by the app, read by extensions)

    var isPro: Bool {
        get { AppGroup.defaults?.bool(forKey: AppGroup.isProDefaultsKey) ?? false }
        set { AppGroup.defaults?.set(newValue, forKey: AppGroup.isProDefaultsKey) }
    }

    /// True when another save is allowed without hitting the paywall.
    var canSaveMore: Bool {
        isPro || count < Plan.freeTierMaxSaves
    }

    var count: Int {
        loadAll().count
    }

    // MARK: - Reading

    func loadAll() -> [SavedScreenshot] {
        queue.sync {
            guard let data = try? Data(contentsOf: AppGroup.indexFileURL),
                  let items = try? decoder.decode([SavedScreenshot].self, from: data)
            else { return [] }
            return items.sorted { $0.capturedAt > $1.capturedAt }
        }
    }

    func imageURL(for item: SavedScreenshot) -> URL? {
        guard let filename = item.imageFilename else { return nil }
        let url = AppGroup.imagesDirectoryURL.appendingPathComponent(filename)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    func imageData(for item: SavedScreenshot) -> Data? {
        guard let url = imageURL(for: item) else { return nil }
        return try? Data(contentsOf: url)
    }

    // MARK: - Writing

    /// Adds an item, optionally with JPEG image data.
    /// Throws `.freeLimitReached` when the free tier is full and the user
    /// is not Pro — callers present the paywall (app) or an explanatory
    /// message (extensions).
    @discardableResult
    func add(_ item: SavedScreenshot, imageData: Data? = nil) throws -> SavedScreenshot {
        var item = item
        return try queue.sync {
            var items = loadAllLocked()
            guard isPro || items.count < Plan.freeTierMaxSaves else {
                throw LibraryError.freeLimitReached
            }
            try ensureDirectoriesLocked()
            if let imageData {
                let filename = "\(item.id.uuidString).jpg"
                let url = AppGroup.imagesDirectoryURL.appendingPathComponent(filename)
                do {
                    try imageData.write(to: url, options: .atomic)
                } catch {
                    throw LibraryError.writeFailed(error.localizedDescription)
                }
                item.imageFilename = filename
            }
            items.insert(item, at: 0)
            try saveLocked(items)
            notifyChanged()
            return item
        }
    }

    func delete(_ item: SavedScreenshot) {
        queue.sync {
            var items = loadAllLocked()
            items.removeAll { $0.id == item.id }
            if let filename = item.imageFilename {
                let url = AppGroup.imagesDirectoryURL.appendingPathComponent(filename)
                try? FileManager.default.removeItem(at: url)
            }
            try? saveLocked(items)
            notifyChanged()
        }
    }

    func setFavorite(_ isFavorite: Bool, for item: SavedScreenshot) {
        queue.sync {
            var items = loadAllLocked()
            guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
            items[index].isFavorite = isFavorite
            try? saveLocked(items)
            notifyChanged()
        }
    }

    // MARK: - Internals (call only on `queue`)

    private func loadAllLocked() -> [SavedScreenshot] {
        guard let data = try? Data(contentsOf: AppGroup.indexFileURL),
              let items = try? decoder.decode([SavedScreenshot].self, from: data)
        else { return [] }
        return items.sorted { $0.capturedAt > $1.capturedAt }
    }

    private func ensureDirectoriesLocked() throws {
        do {
            try FileManager.default.createDirectory(
                at: AppGroup.imagesDirectoryURL,
                withIntermediateDirectories: true
            )
        } catch {
            throw LibraryError.writeFailed(error.localizedDescription)
        }
    }

    private func saveLocked(_ items: [SavedScreenshot]) throws {
        try ensureDirectoriesLocked()
        do {
            let data = try encoder.encode(items)
            try data.write(to: AppGroup.indexFileURL, options: .atomic)
        } catch let error as LibraryError {
            throw error
        } catch {
            throw LibraryError.writeFailed(error.localizedDescription)
        }
    }

    private func notifyChanged() {
        DispatchQueue.main.async {
            NotificationCenter.default.post(name: Self.didChangeNotification, object: nil)
        }
    }
}

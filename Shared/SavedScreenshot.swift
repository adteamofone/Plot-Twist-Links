import Foundation

/// Where a saved item came from.
enum CaptureSource: String, Codable {
    case safariExtension
    case shareExtension
    case manual
}

/// One saved "clickable screenshot": an image of a page plus the exact,
/// resolved target URL captured from the browser at save time.
///
/// The whole point of Plot Twist: `targetURL` is the real destination the
/// browser resolved (past pretty links, shorteners and redirect chains),
/// read from the DOM / address bar at capture time — never guessed later
/// from the image.
struct SavedScreenshot: Identifiable, Codable, Equatable {
    var id: UUID
    /// Exact resolved URL the screenshot links to.
    var targetURL: URL
    /// Page title at capture time (may be empty for manual adds).
    var title: String
    /// When it was captured.
    var capturedAt: Date
    /// Filename (inside the shared Images directory) of the screenshot,
    /// or nil if no image was captured (e.g. a bare shared link).
    var imageFilename: String?
    /// Remote preview image (og:image) captured by the Safari extension,
    /// used as a fallback thumbnail when no screenshot image exists.
    var previewImageURL: URL?
    var isFavorite: Bool
    var source: CaptureSource

    init(
        id: UUID = UUID(),
        targetURL: URL,
        title: String,
        capturedAt: Date = Date(),
        imageFilename: String? = nil,
        previewImageURL: URL? = nil,
        isFavorite: Bool = false,
        source: CaptureSource
    ) {
        self.id = id
        self.targetURL = targetURL
        self.title = title
        self.capturedAt = capturedAt
        self.imageFilename = imageFilename
        self.previewImageURL = previewImageURL
        self.isFavorite = isFavorite
        self.source = source
    }

    /// Host used for grouping/filtering, e.g. "www.nytimes.com" → "nytimes.com".
    var domain: String {
        guard let host = targetURL.host?.lowercased() else { return "unknown" }
        return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
    }

    var displayTitle: String {
        title.isEmpty ? domain : title
    }
}

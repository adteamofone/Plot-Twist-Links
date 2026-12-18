import Foundation
import SafariServices
import UIKit

/// Native side of the Safari Web Extension.
///
/// The JavaScript popup sends one native message per save:
///
///     {
///       "action": "save",
///       "url": "https://…",            // exact resolved target URL
///       "title": "Page title",
///       "previewImageURL": "https://…" // optional og:image
///       "imageDataBase64": "…"         // optional visible-tab capture
///     }
///
/// We write it into the shared App Group library and reply:
///
///     { "ok": true,  "remainingFreeSaves": 3 }
///     { "ok": false, "error": "freeLimit" | "badURL" | "saveFailed",
///       "message": "…" }
///
/// The free-tier gate is enforced here too (via the entitlement flag the
/// app mirrors into App Group defaults): at the limit, the save is
/// refused and the popup tells the user to open the app to upgrade —
/// extensions can't present the app's paywall.
final class SafariWebExtensionHandler: NSObject, NSExtensionRequestHandling {
    func beginRequest(with context: NSExtensionContext) {
        guard let item = context.inputItems.first as? NSExtensionItem,
              let message = item.userInfo?[SFExtensionMessageKey] as? [String: Any]
        else {
            respond(context, ["ok": false, "error": "badMessage",
                              "message": "No message received."])
            return
        }

        guard (message["action"] as? String) == "save",
              let urlString = message["url"] as? String,
              let url = URL(string: urlString),
              url.scheme == "http" || url.scheme == "https"
        else {
            respond(context, ["ok": false, "error": "badURL",
                              "message": "That page doesn't have a saveable link."])
            return
        }

        let title = (message["title"] as? String) ?? ""
        let previewImageURL = (message["previewImageURL"] as? String)
            .flatMap { URL(string: $0) }
        let imageData = jpegData(fromBase64: message["imageDataBase64"] as? String)

        let saved = SavedScreenshot(
            targetURL: url,
            title: title,
            previewImageURL: previewImageURL,
            source: .safariExtension
        )

        do {
            try LibraryStore.shared.add(saved, imageData: imageData)
            let remaining = LibraryStore.shared.isPro
                ? -1 // unlimited
                : max(0, Plan.freeTierMaxSaves - LibraryStore.shared.count)
            respond(context, ["ok": true, "remainingFreeSaves": remaining])
        } catch LibraryError.freeLimitReached {
            respond(context, [
                "ok": false,
                "error": "freeLimit",
                "message": "You've used your \(Plan.freeTierMaxSaves) free saves. Open Plot Twist to go unlimited.",
            ])
        } catch {
            respond(context, [
                "ok": false,
                "error": "saveFailed",
                "message": error.localizedDescription,
            ])
        }
    }

    /// captureVisibleTab hands us a PNG data URL's base64 payload.
    /// Re-encode as JPEG to keep the shared container small.
    private func jpegData(fromBase64 base64: String?) -> Data? {
        guard let base64, !base64.isEmpty,
              let pngData = Data(base64Encoded: base64),
              let image = UIImage(data: pngData)
        else { return nil }
        return image.jpegData(compressionQuality: 0.8)
    }

    private func respond(_ context: NSExtensionContext, _ message: [String: Any]) {
        let item = NSExtensionItem()
        item.userInfo = [SFExtensionMessageKey: message]
        context.completeRequest(returningItems: [item], completionHandler: nil)
    }
}

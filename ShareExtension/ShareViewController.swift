import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// Share Extension entry point: accept a shared URL (and image when the
/// host app provides one) and save it into the shared library.
///
/// Note the honest limitation vs the Safari extension: a shared URL is
/// whatever the host app hands us — if it's a shortener, it stays a
/// shortener. Only the Safari extension reads the resolved target from
/// the live page. See SPEC.md.
final class ShareViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        let shareView = ShareView(
            extensionContext: extensionContext,
            onFinish: { [weak self] in
                self?.extensionContext?.completeRequest(returningItems: nil)
            },
            onCancel: { [weak self] in
                self?.extensionContext?.cancelRequest(
                    withError: NSError(domain: "com.plottwist.share", code: 0)
                )
            }
        )
        let host = UIHostingController(rootView: shareView)
        addChild(host)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(host.view)
        host.didMove(toParent: self)
    }
}

struct ShareView: View {
    let extensionContext: NSExtensionContext?
    let onFinish: () -> Void
    let onCancel: () -> Void

    @State private var sharedURL: URL?
    @State private var sharedImage: UIImage?
    @State private var titleText = ""
    @State private var statusMessage: String?
    @State private var isSaving = false
    @State private var didSave = false

    var body: some View {
        NavigationStack {
            Form {
                if let sharedImage {
                    Section {
                        Image(uiImage: sharedImage)
                            .resizable()
                            .scaledToFit()
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                }
                Section("Link") {
                    if let sharedURL {
                        Text(sharedURL.absoluteString)
                            .font(.subheadline)
                            .foregroundStyle(.blue)
                            .textSelection(.enabled)
                    } else {
                        Text("No link found in what you shared.")
                            .foregroundStyle(.secondary)
                    }
                    TextField("Title (optional)", text: $titleText)
                }
                if let statusMessage {
                    Section {
                        Text(statusMessage)
                            .foregroundStyle(didSave ? .green : .red)
                    }
                }
            }
            .navigationTitle("Save to Plot Twist")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { onCancel() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(didSave ? "Done" : "Save") {
                        didSave ? onFinish() : save()
                    }
                    .disabled(sharedURL == nil || isSaving)
                }
            }
            .task { await loadSharedContent() }
        }
    }

    // MARK: - Extraction

    private func loadSharedContent() async {
        guard let items = extensionContext?.inputItems as? [NSExtensionItem] else { return }
        for item in items {
            if titleText.isEmpty, let title = item.attributedTitle?.string, !title.isEmpty {
                titleText = title
            }
            for provider in item.attachments ?? [] {
                if sharedURL == nil,
                   provider.hasItemConformingToTypeIdentifier(UTType.url.identifier),
                   let loaded = try? await provider.loadItem(
                       forTypeIdentifier: UTType.url.identifier
                   ),
                   let url = loaded as? URL {
                    sharedURL = url
                }
                if sharedImage == nil,
                   provider.hasItemConformingToTypeIdentifier(UTType.image.identifier),
                   let loaded = try? await provider.loadItem(
                       forTypeIdentifier: UTType.image.identifier
                   ),
                   let image = Self.image(from: loaded) {
                    sharedImage = image
                }
                // Plain text that contains a URL (common from chat apps).
                if sharedURL == nil,
                   provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier),
                   let loaded = try? await provider.loadItem(
                       forTypeIdentifier: UTType.plainText.identifier
                   ),
                   let text = loaded as? String {
                    sharedURL = Self.firstURL(in: text)
                    if titleText.isEmpty {
                        titleText = text.trimmingCharacters(in: .whitespacesAndNewlines)
                    }
                }
            }
        }
    }

    /// Host apps deliver shared images three ways: a UIImage, raw Data,
    /// or a file URL. Handle all three so the image doesn't silently drop.
    private static func image(from loaded: NSSecureCoding?) -> UIImage? {
        if let image = loaded as? UIImage {
            return image
        }
        if let data = loaded as? Data {
            return UIImage(data: data)
        }
        if let url = loaded as? URL, url.isFileURL,
           let data = try? Data(contentsOf: url) {
            return UIImage(data: data)
        }
        return nil
    }

    private static func firstURL(in text: String) -> URL? {
        let detector = try? NSDataDetector(
            types: NSTextCheckingResult.CheckingType.link.rawValue
        )
        let range = NSRange(text.startIndex..., in: text)
        return detector?.firstMatch(in: text, range: range)?.url
    }

    // MARK: - Save

    private func save() {
        guard let sharedURL else { return }
        isSaving = true
        let item = SavedScreenshot(
            targetURL: sharedURL,
            title: titleText.trimmingCharacters(in: .whitespacesAndNewlines),
            source: .shareExtension
        )
        let imageData = sharedImage?.jpegData(compressionQuality: 0.8)
        do {
            try LibraryStore.shared.add(item, imageData: imageData)
            didSave = true
            statusMessage = LibraryStore.shared.isPro
                ? "Saved to Plot Twist."
                : "Saved. \(max(0, Plan.freeTierMaxSaves - LibraryStore.shared.count)) free saves left."
        } catch LibraryError.freeLimitReached {
            statusMessage = "You've used your \(Plan.freeTierMaxSaves) free saves. Open Plot Twist to go unlimited."
        } catch {
            statusMessage = error.localizedDescription
        }
        isSaving = false
    }
}

import SwiftUI

/// Manual add: paste a URL (and optional title). This is also the in-app
/// path that exercises the free-tier gate — LibraryView only presents
/// this sheet when a save is allowed, and the store double-checks.
struct AddLinkView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var library: LibraryViewModel

    @State private var urlText = ""
    @State private var titleText = ""
    @State private var errorMessage: String?

    private var parsedURL: URL? {
        let trimmed = urlText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if let url = URL(string: trimmed), url.scheme != nil, url.host != nil {
            return url
        }
        // Forgive a missing scheme ("example.com/page").
        return URL(string: "https://\(trimmed)")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Link") {
                    TextField("https://example.com/page", text: $urlText)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("Title (optional)", text: $titleText)
                }
                Section {
                    Text("Tip: saving from Safari with the Plot Twist extension also captures a screenshot and resolves shortened links automatically.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                if let errorMessage {
                    Section {
                        Text(errorMessage).foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Add Link")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(parsedURL == nil)
                }
            }
        }
    }

    private func save() {
        guard let url = parsedURL else { return }
        let item = SavedScreenshot(
            targetURL: url,
            title: titleText.trimmingCharacters(in: .whitespacesAndNewlines),
            source: .manual
        )
        do {
            try LibraryStore.shared.add(item)
            library.reload()
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

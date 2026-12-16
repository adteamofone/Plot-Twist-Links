import SwiftUI

/// Detail: full screenshot, exact stored URL, open/copy/share/delete/favorite.
struct DetailView: View {
    let item: SavedScreenshot

    @EnvironmentObject private var library: LibraryViewModel
    @Environment(\.openURL) private var openURL
    @Environment(\.dismiss) private var dismiss

    /// Live copy from the library so favorite toggles reflect immediately.
    private var current: SavedScreenshot {
        library.items.first { $0.id == item.id } ?? item
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                screenshot
                VStack(alignment: .leading, spacing: 6) {
                    Text(current.displayTitle)
                        .font(.title3.bold())
                    Text(current.targetURL.absoluteString)
                        .font(.subheadline)
                        .foregroundStyle(.blue)
                        .textSelection(.enabled)
                    Text("Saved \(current.capturedAt.formatted(date: .abbreviated, time: .shortened)) · \(sourceLabel)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Button {
                    openURL(current.targetURL)
                } label: {
                    Label("Open Link", systemImage: "safari")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                HStack(spacing: 12) {
                    Button {
                        UIPasteboard.general.url = current.targetURL
                    } label: {
                        Label("Copy URL", systemImage: "doc.on.doc")
                            .frame(maxWidth: .infinity)
                    }
                    ShareLink(item: current.targetURL) {
                        Label("Share", systemImage: "square.and.arrow.up")
                            .frame(maxWidth: .infinity)
                    }
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
            }
            .padding()
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        library.toggleFavorite(current)
                    } label: {
                        Label(
                            current.isFavorite ? "Remove Favorite" : "Favorite",
                            systemImage: current.isFavorite ? "star.slash" : "star"
                        )
                    }
                    Button(role: .destructive) {
                        library.delete(current)
                        dismiss()
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
    }

    private var sourceLabel: String {
        switch current.source {
        case .safariExtension: return "via Safari extension"
        case .shareExtension: return "via Share sheet"
        case .manual: return "added manually"
        }
    }

    @ViewBuilder
    private var screenshot: some View {
        if let data = LibraryStore.shared.imageData(for: current),
           let image = UIImage(data: data) {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .clipShape(RoundedRectangle(cornerRadius: 12))
        } else if let previewURL = current.previewImageURL {
            AsyncImage(url: previewURL) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().scaledToFit()
                default:
                    placeholder
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 12))
        } else {
            placeholder
                .frame(height: 180)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private var placeholder: some View {
        ZStack {
            Color(.tertiarySystemBackground)
            VStack(spacing: 8) {
                Image(systemName: "link.circle")
                    .font(.system(size: 44))
                Text("No screenshot — link only")
                    .font(.subheadline)
            }
            .foregroundStyle(.secondary)
        }
    }
}

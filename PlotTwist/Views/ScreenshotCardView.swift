import SwiftUI

/// One library card: screenshot (or preview/placeholder), title, domain,
/// capture date, favorite star.
struct ScreenshotCardView: View {
    let item: SavedScreenshot

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            thumbnail
                .frame(height: 120)
                .frame(maxWidth: .infinity)
                .clipped()
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(alignment: .topTrailing) {
                    if item.isFavorite {
                        Image(systemName: "star.fill")
                            .foregroundStyle(.yellow)
                            .padding(6)
                            .background(.black.opacity(0.35), in: Circle())
                            .padding(6)
                    }
                }
            Text(item.displayTitle)
                .font(.subheadline.bold())
                .foregroundStyle(.primary)
                .lineLimit(2)
            HStack(spacing: 4) {
                Image(systemName: "link")
                Text(item.domain)
                    .lineLimit(1)
                Spacer()
                Text(item.capturedAt, style: .date)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(10)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    @ViewBuilder
    private var thumbnail: some View {
        if let data = LibraryStore.shared.imageData(for: item),
           let image = UIImage(data: data) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
        } else if let previewURL = item.previewImageURL {
            AsyncImage(url: previewURL) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().scaledToFill()
                default:
                    placeholder
                }
            }
        } else {
            placeholder
        }
    }

    private var placeholder: some View {
        ZStack {
            Color(.tertiarySystemBackground)
            Image(systemName: "link.circle")
                .font(.system(size: 36))
                .foregroundStyle(.secondary)
        }
    }
}

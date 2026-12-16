import SwiftUI

/// First-run / empty state. Doubles as the extension setup guide, since
/// the Safari extension is the main capture path and iOS requires the
/// user to enable it manually.
struct EmptyLibraryView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 10) {
                    Image(systemName: "camera.viewfinder")
                        .font(.system(size: 56))
                        .foregroundStyle(.blue)
                    Text("Screenshots that stay clickable")
                        .font(.title2.bold())
                        .multilineTextAlignment(.center)
                    Text("Plot Twist saves a screenshot of any page together with its exact link — so the link still works long after the screenshot would have gone dead.")
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                VStack(alignment: .leading, spacing: 16) {
                    step(
                        number: 1,
                        title: "Turn on the Safari extension",
                        detail: "Settings → Safari → Extensions → Plot Twist → Allow."
                    )
                    step(
                        number: 2,
                        title: "Save from any page",
                        detail: "In Safari, tap the puzzle-piece icon, choose Plot Twist, and tap Save. The real link target is captured from the page itself — shorteners and pretty links included."
                    )
                    step(
                        number: 3,
                        title: "Or share from any app",
                        detail: "Use the Share sheet and pick Plot Twist to save a link from anywhere."
                    )
                }
                Text("Your first \(Plan.freeTierMaxSaves) saves are free.")
                    .font(.subheadline.bold())
            }
            .padding()
        }
    }

    private func step(number: Int, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.headline)
                .foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(Color.blue, in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

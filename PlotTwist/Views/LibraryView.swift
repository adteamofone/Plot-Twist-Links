import SwiftUI

enum LibraryFilter: Equatable {
    case all
    case favorites
    case domain(String)
}

enum LibrarySort: String, CaseIterable {
    case newest = "Newest first"
    case oldest = "Oldest first"
    case titleAZ = "Title A–Z"
}

/// The library: searchable, filterable grid of saved clickable screenshots.
/// Tapping a card opens the detail view; the link button opens the stored
/// target URL directly.
struct LibraryView: View {
    @EnvironmentObject private var library: LibraryViewModel
    @EnvironmentObject private var store: StoreManager
    @Environment(\.scenePhase) private var scenePhase

    @State private var searchText = ""
    @State private var filter: LibraryFilter = .all
    @State private var sort: LibrarySort = .newest
    @State private var showingAddLink = false
    @State private var showingPaywall = false

    private var visibleItems: [SavedScreenshot] {
        var result = library.items
        switch filter {
        case .all:
            break
        case .favorites:
            result = result.filter(\.isFavorite)
        case .domain(let domain):
            result = result.filter { $0.domain == domain }
        }
        if !searchText.isEmpty {
            let query = searchText.lowercased()
            result = result.filter {
                $0.title.lowercased().contains(query)
                    || $0.domain.contains(query)
                    || $0.targetURL.absoluteString.lowercased().contains(query)
            }
        }
        switch sort {
        case .newest:
            result.sort { $0.capturedAt > $1.capturedAt }
        case .oldest:
            result.sort { $0.capturedAt < $1.capturedAt }
        case .titleAZ:
            result.sort { $0.displayTitle.lowercased() < $1.displayTitle.lowercased() }
        }
        return result
    }

    var body: some View {
        NavigationStack {
            Group {
                if library.items.isEmpty {
                    EmptyLibraryView()
                } else {
                    grid
                }
            }
            .navigationTitle("Plot Twist")
            .searchable(text: $searchText, prompt: "Search title, site, or URL")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    filterMenu
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        addTapped()
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Add link")
                }
            }
            .sheet(isPresented: $showingAddLink) {
                AddLinkView()
            }
            .sheet(isPresented: $showingPaywall) {
                PaywallView()
            }
            .onChange(of: scenePhase) { _, phase in
                // Extensions write while we're backgrounded — pick up
                // their saves (and re-mirror entitlement) on return.
                if phase == .active {
                    library.reload()
                    Task { await store.refreshEntitlements() }
                }
            }
        }
    }

    private var grid: some View {
        ScrollView {
            if !store.isPro {
                freeTierBanner
            }
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 160), spacing: 16)],
                spacing: 16
            ) {
                ForEach(visibleItems) { item in
                    NavigationLink {
                        DetailView(item: item)
                    } label: {
                        ScreenshotCardView(item: item)
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button {
                            library.toggleFavorite(item)
                        } label: {
                            Label(
                                item.isFavorite ? "Remove Favorite" : "Favorite",
                                systemImage: item.isFavorite ? "star.slash" : "star"
                            )
                        }
                        Button(role: .destructive) {
                            library.delete(item)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                }
            }
            .padding()
            if visibleItems.isEmpty {
                Text("Nothing matches that search.")
                    .foregroundStyle(.secondary)
                    .padding(.top, 40)
            }
        }
    }

    private var freeTierBanner: some View {
        HStack {
            Text("\(library.items.count) of \(Plan.freeTierMaxSaves) free saves used")
                .font(.subheadline)
            Spacer()
            Button("Go unlimited") { showingPaywall = true }
                .font(.subheadline.bold())
        }
        .padding(.horizontal)
        .padding(.top, 12)
    }

    private var filterMenu: some View {
        Menu {
            Button {
                filter = .all
            } label: {
                Label("All", systemImage: filter == .all ? "checkmark" : "square.grid.2x2")
            }
            Button {
                filter = .favorites
            } label: {
                Label("Favorites", systemImage: filter == .favorites ? "checkmark" : "star")
            }
            if !library.domains.isEmpty {
                Divider()
                ForEach(library.domains, id: \.self) { domain in
                    Button {
                        filter = .domain(domain)
                    } label: {
                        Label(domain, systemImage: filter == .domain(domain) ? "checkmark" : "globe")
                    }
                }
            }
            Divider()
            Picker("Sort", selection: $sort) {
                ForEach(LibrarySort.allCases, id: \.self) { option in
                    Text(option.rawValue).tag(option)
                }
            }
        } label: {
            Image(systemName: "line.3.horizontal.decrease.circle")
        }
        .accessibilityLabel("Filter and sort")
    }

    /// The gate: free users at the limit get the paywall instead of the
    /// add form. (Extensions enforce the same limit on their side.)
    private func addTapped() {
        if store.isPro || library.items.count < Plan.freeTierMaxSaves {
            showingAddLink = true
        } else {
            showingPaywall = true
        }
    }
}

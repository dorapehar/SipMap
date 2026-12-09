import SwiftUI
import SwiftData

// Defines the four main navigation tabs and their SF Symbol icons
enum SipTab: Int, CaseIterable {
    case map = 0
    case search = 1
    case visits = 2
    case favorites = 3

    var title: String {
        switch self {
        case .map: return "Map"
        case .search: return "Search"
        case .visits: return "Visits"
        case .favorites: return "Favorites"
        }
    }

    var icon: String {
        switch self {
        case .map: return "map.fill"
        case .search: return "magnifyingglass"
        case .visits: return "list.bullet.rectangle.portrait"
        case .favorites: return "heart.fill"
        }
    }
}

// Root view that switches between the four screens and renders the custom bottom tab bar
struct ContentView: View {
    @State private var selectedTab: SipTab = .map

    var body: some View {
        VStack(spacing: 0) {
            // Active screen content
            Group {
                switch selectedTab {
                case .map:
                    MapHomeView()
                case .search:
                    CafeSearchView(isWishlistMode: false)
                case .visits:
                    VisitsListView()
                case .favorites:
                    FavoritesView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Custom Wireframe Tab Bar
            HStack(spacing: 0) {
                ForEach(SipTab.allCases, id: \.self) { tab in
                    Button {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            selectedTab = tab
                        }
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: tab.icon)
                                .font(.system(size: 20, weight: selectedTab == tab ? .bold : .medium))
                                .foregroundStyle(SipTheme.espresso)

                            Text(tab.title)
                                .font(.caption2.weight(selectedTab == tab ? .bold : .medium))
                                .foregroundStyle(SipTheme.espresso)

                            // Small indicator dot under the active tab
                            Circle()
                                .fill(selectedTab == tab ? SipTheme.espresso : Color.clear)
                                .frame(width: 5, height: 5)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 10)
                        .padding(.bottom, 6)
                    }
                    .buttonStyle(.plain)
                }
            }
            .background(SipTheme.headerBar.ignoresSafeArea(edges: .bottom))
        }
    }
}

// Xcode canvas preview using an in-memory SwiftData container
#Preview {
    ContentView()
        .modelContainer(for: [Cafe.self, Visit.self, VisitPhoto.self], inMemory: true)
}

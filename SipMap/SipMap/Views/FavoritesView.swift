import SwiftUI
import SwiftData

// Displays all cafes the user has hearted, with search, sorting, and country filters
struct FavoritesView: View {
    @Query private var cafes: [Cafe]

    @State private var searchText = ""
    @State private var sortOrder: SipSortOrder = .newest
    @State private var selectedCountry: String?
    @State private var showAddCafeSheet = false

    // Filters SwiftData cafes down to only the favorited ones
    private var favoriteCafes: [Cafe] {
        cafes.filter { $0.isFavorite }
    }

    // Builds the sorted list of unique countries and flag emojis for the filter bar
    private var availableCountries: [(name: String, flag: String)] {
        var seen = Set<String>()
        var list: [(name: String, flag: String)] = []
        for cafe in favoriteCafes {
            let trimmed = cafe.country.trimmingCharacters(in: .whitespaces)
            if !trimmed.isEmpty && !seen.contains(trimmed) {
                seen.insert(trimmed)
                list.append((name: trimmed, flag: cafe.countryCode.flagEmoji))
            }
        }
        return list.sorted { $0.name < $1.name }
    }

    // Applies the selected country sort, search query, and Newest/Oldest sort order
    private var filteredFavorites: [Cafe] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        let searched = favoriteCafes.filter { cafe in
            if let selectedCountry,
               cafe.country.trimmingCharacters(in: .whitespaces) != selectedCountry {
                return false
            }

            guard !query.isEmpty else { return true }
            let nameMatch = cafe.name.lowercased().contains(query)
            let cityMatch = cafe.city.lowercased().contains(query)
            let countryMatch = cafe.country.lowercased().contains(query)
            return nameMatch || cityMatch || countryMatch
        }

        return searched.sorted {
            let firstDate = $0.latestVisit?.date ?? .distantPast
            let secondDate = $1.latestVisit?.date ?? .distantPast
            return sortOrder == .newest ? firstDate > secondDate : firstDate < secondDate
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Header + Search + Newest/Oldest + Country Filter
                VStack(spacing: 12) {
                    HStack {
                        Text("Favorites")
                            .font(.title2.bold())
                            .foregroundStyle(.white)
                        Spacer()
                        Text("\(favoriteCafes.count) \(favoriteCafes.count == 1 ? "Favorite" : "Favorites")")
                            .font(.caption.bold())
                            .foregroundStyle(SipTheme.espresso)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(SipTheme.cardElevated)
                            .clipShape(Capsule())
                    }

                    if !favoriteCafes.isEmpty {
                        // Search bar for filtering favorites by cafe name, city, or country
                        HStack(spacing: 8) {
                            Image(systemName: "magnifyingglass")
                                .foregroundStyle(SipTheme.secondaryText)
                            TextField("Search favorites by cafe or city", text: $searchText)
                                .foregroundStyle(SipTheme.espresso)
                                .autocorrectionDisabled()
                            if !searchText.isEmpty {
                                Button {
                                    searchText = ""
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundStyle(SipTheme.secondaryText)
                                }
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(SipTheme.cardElevated)
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                        // Horizontal pill bar for sort order and country filtering
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(SipSortOrder.allCases) { option in
                                    Button {
                                        withAnimation(.easeInOut(duration: 0.15)) {
                                            sortOrder = option
                                        }
                                    } label: {
                                        Text(option.rawValue)
                                            .font(.caption.bold())
                                            .foregroundStyle(sortOrder == option ? .white : SipTheme.espresso)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 6)
                                            .background(sortOrder == option ? SipTheme.espresso : SipTheme.cardElevated)
                                            .clipShape(Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }

                                if !availableCountries.isEmpty {
                                    Rectangle()
                                        .fill(Color.white.opacity(0.35))
                                        .frame(width: 1, height: 18)

                                    Button {
                                        withAnimation(.easeInOut(duration: 0.15)) {
                                            selectedCountry = nil
                                        }
                                    } label: {
                                        Text("All Countries")
                                            .font(.caption.bold())
                                            .foregroundStyle(selectedCountry == nil ? .white : SipTheme.espresso)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 6)
                                            .background(selectedCountry == nil ? SipTheme.espresso : SipTheme.cardElevated)
                                            .clipShape(Capsule())
                                    }
                                    .buttonStyle(.plain)

                                    ForEach(availableCountries, id: \.name) { country in
                                        Button {
                                            withAnimation(.easeInOut(duration: 0.15)) {
                                                selectedCountry = (selectedCountry == country.name) ? nil : country.name
                                            }
                                        } label: {
                                            Text("\(country.flag) \(country.name)")
                                                .font(.caption.bold())
                                                .foregroundStyle(selectedCountry == country.name ? .white : SipTheme.espresso)
                                                .padding(.horizontal, 12)
                                                .padding(.vertical, 6)
                                                .background(selectedCountry == country.name ? SipTheme.espresso : SipTheme.cardElevated)
                                                .clipShape(Capsule())
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding()
                .background(SipTheme.headerBar.ignoresSafeArea(edges: .top))

                // Empty states vs. filtered list of favorite cafe visit cards
                if favoriteCafes.isEmpty {
                    EmptyStateView(
                        title: "No favorite cafes",
                        subtitle: "You don't have any favorite cafes yet.",
                        buttonTitle: "+ Add a cafe"
                    ) {
                        showAddCafeSheet = true
                    }
                } else if filteredFavorites.isEmpty {
                    EmptyStateView(
                        title: "No cafe found",
                        subtitle: "We couldn't find any favorite cafe matching your search or country filter.",
                        buttonTitle: "Clear filters"
                    ) {
                        searchText = ""
                        selectedCountry = nil
                    }
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 14) {
                            ForEach(filteredFavorites) { cafe in
                                if let latest = cafe.latestVisit {
                                    NavigationLink(destination: VisitDetailView(visit: latest)) {
                                        VisitRowCard(visit: latest)
                                    }
                                    .buttonStyle(.plain)
                                    .padding(.horizontal)
                                }
                            }
                        }
                        .padding(.vertical, 14)
                    }
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .background(SipTheme.background)
            .sheet(isPresented: $showAddCafeSheet) {
                CafeSearchView(isWishlistMode: false)
            }
        }
    }
}

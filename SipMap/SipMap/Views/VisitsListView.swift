import SwiftUI
import SwiftData

// Sort options shared between the Visits and Favorites tabs
enum SipSortOrder: String, CaseIterable, Identifiable {
    case newest = "Newest"
    case oldest = "Oldest"

    var id: String { rawValue }
}

// Chronological journal of all logged visits grouped by month, plus the saved wishlist section
struct VisitsListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Visit.date, order: .reverse) private var visits: [Visit]
    @Query private var cafes: [Cafe]

    @State private var searchText = ""
    @State private var sortOrder: SipSortOrder = .newest
    @State private var selectedCountry: String?
    @State private var showAddVisitSheet = false
    @State private var showWishlistSearch = false
    @State private var wishlistCandidateToLog: CafeCandidate?

    // Cafes saved to visit later that don't have any logged visits yet
    private var wishlistCafes: [Cafe] {
        cafes.filter { $0.isWishlist }
    }

    // Builds the sorted list of unique countries and flag emojis for the filter bar
    private var availableCountries: [(name: String, flag: String)] {
        var seen = Set<String>()
        var list: [(name: String, flag: String)] = []
        for visit in visits {
            guard let cafe = visit.cafe else { continue }
            let trimmed = cafe.country.trimmingCharacters(in: .whitespaces)
            if !trimmed.isEmpty && !seen.contains(trimmed) {
                seen.insert(trimmed)
                list.append((name: trimmed, flag: cafe.countryCode.flagEmoji))
            }
        }
        return list.sorted { $0.name < $1.name }
    }

    // Filters visits by selected country and keyword search across cafe, city, country, or ordered items
    private var filteredVisits: [Visit] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        let searched = visits.filter { visit in
            if let selectedCountry,
               visit.cafe?.country.trimmingCharacters(in: .whitespaces) != selectedCountry {
                return false
            }

            guard !query.isEmpty else { return true }
            let nameMatch = visit.cafe?.name.lowercased().contains(query) ?? false
            let cityMatch = visit.cafe?.city.lowercased().contains(query) ?? false
            let countryMatch = visit.cafe?.country.lowercased().contains(query) ?? false
            let itemMatch = visit.items.contains { $0.name.lowercased().contains(query) }
            return nameMatch || cityMatch || countryMatch || itemMatch
        }

        return searched.sorted {
            sortOrder == .newest ? $0.date > $1.date : $0.date < $1.date
        }
    }

    // Groups filtered visits under "Month Year" section headers while respecting the active sort order
    private var groupedByMonth: [(monthTitle: String, visits: [Visit])] {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"

        let dict = Dictionary(grouping: filteredVisits) { visit in
            formatter.string(from: visit.date)
        }

        return dict.map { (key, value) in
            let sortedVisits = value.sorted {
                sortOrder == .newest ? $0.date > $1.date : $0.date < $1.date
            }
            return (monthTitle: key, visits: sortedVisits)
        }
        .sorted {
            let firstDate = $0.visits.first?.date ?? .distantPast
            let secondDate = $1.visits.first?.date ?? .distantPast
            return sortOrder == .newest ? firstDate > secondDate : firstDate < secondDate
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Header + Search + Newest/Oldest + Country Filter
                VStack(spacing: 12) {
                    HStack {
                        Text("Visits")
                            .font(.title2.bold())
                            .foregroundStyle(.white)
                        Spacer()
                        Text("\(visits.count) \(visits.count == 1 ? "visit" : "visits")")
                            .font(.caption.bold())
                            .foregroundStyle(SipTheme.espresso)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(SipTheme.cardElevated)
                            .clipShape(Capsule())
                    }

                    if !visits.isEmpty {
                        // Search bar for filtering visits by cafe name, city, country, or ordered item
                        HStack(spacing: 8) {
                            Image(systemName: "magnifyingglass")
                                .foregroundStyle(SipTheme.secondaryText)
                            TextField("Search by cafe, city, or drink", text: $searchText)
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

                // Empty states vs. month-grouped visit cards and wishlist rows
                if visits.isEmpty && wishlistCafes.isEmpty {
                    EmptyStateView(
                        title: "No visited cafes",
                        subtitle: "You don't have any visited cafes yet.",
                        buttonTitle: "+ Add a cafe"
                    ) {
                        showAddVisitSheet = true
                    }
                } else if !visits.isEmpty && filteredVisits.isEmpty {
                    EmptyStateView(
                        title: "No cafe found",
                        subtitle: "We couldn't find any visit matching your search or country filter.",
                        buttonTitle: "Clear filters"
                    ) {
                        searchText = ""
                        selectedCountry = nil
                    }
                } else {
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 14) {
                            ForEach(groupedByMonth, id: \.monthTitle) { section in
                                Text(section.monthTitle.uppercased())
                                    .font(.caption.bold())
                                    .foregroundStyle(SipTheme.secondaryText)
                                    .padding(.horizontal)
                                    .padding(.top, 6)

                                ForEach(section.visits) { visit in
                                    NavigationLink(destination: VisitDetailView(visit: visit)) {
                                        VisitRowCard(visit: visit)
                                    }
                                    .buttonStyle(.plain)
                                    .padding(.horizontal)
                                }
                            }

                            // Wishlist Section inside Visits
                            HStack {
                                Text("WISHLIST TO VISIT LATER")
                                    .font(.caption.bold())
                                    .foregroundStyle(SipTheme.secondaryText)
                                Spacer()
                                Button("+ Add") {
                                    showWishlistSearch = true
                                }
                                .font(.caption.bold())
                                .foregroundStyle(SipTheme.espresso)
                            }
                            .padding(.horizontal)
                            .padding(.top, 12)

                            if wishlistCafes.isEmpty {
                                Text("Save cafes you want to try next.")
                                    .font(.caption)
                                    .foregroundStyle(SipTheme.secondaryText)
                                    .padding(.horizontal)
                            } else {
                                // Tapping a wishlist cafe opens VisitFormView to log a visit and convert it
                                ForEach(wishlistCafes) { cafe in
                                    HStack {
                                        Button {
                                            wishlistCandidateToLog = CafeCandidate(
                                                name: cafe.name,
                                                address: cafe.address,
                                                city: cafe.city,
                                                country: cafe.country,
                                                countryCode: cafe.countryCode,
                                                coordinate: cafe.coordinate
                                            )
                                        } label: {
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(cafe.name)
                                                    .font(.headline)
                                                    .foregroundStyle(SipTheme.espresso)
                                                Text("\(cafe.city), \(cafe.country) \(cafe.countryCode.flagEmoji)")
                                                    .font(.caption)
                                                    .foregroundStyle(SipTheme.secondaryText)
                                            }
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                        }
                                        .buttonStyle(.plain)

                                        Button(role: .destructive) {
                                            modelContext.delete(cafe)
                                            try? modelContext.save()
                                        } label: {
                                            Image(systemName: "trash")
                                                .font(.caption)
                                        }
                                    }
                                    .padding()
                                    .background(SipTheme.cardSurface.opacity(0.85))
                                    .clipShape(RoundedRectangle(cornerRadius: 14))
                                    .padding(.horizontal)
                                }
                            }
                        }
                        .padding(.vertical, 12)
                    }
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .background(SipTheme.background)
            .navigationDestination(item: $wishlistCandidateToLog) { candidate in
                VisitFormView(candidate: candidate, existingVisit: nil)
            }
            .sheet(isPresented: $showAddVisitSheet) {
                CafeSearchView(isWishlistMode: false)
            }
            .sheet(isPresented: $showWishlistSearch) {
                CafeSearchView(isWishlistMode: true)
            }
        }
    }
}

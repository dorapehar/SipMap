import SwiftUI
import SwiftData

// Screen for finding a cafe by name, using nearby GPS, or pinning a missing spot
struct CafeSearchView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var locationService = LocationSearchService()

    // When true, selecting a cafe saves it to the wishlist instead of opening the visit form
    var isWishlistMode: Bool = false

    @State private var query = ""
    @State private var results: [CafeCandidate] = []
    @State private var isSearching = false
    @State private var showMissingCafeSheet = false
    @State private var manualCafeName = ""
    @State private var selectedCandidate: CafeCandidate?

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(SipTheme.secondaryText)
                    TextField("Search cafe or bakery...", text: $query)
                        .textInputAutocapitalization(.words)
                        .onSubmit { Task { await performSearch() } }
                    if !query.isEmpty {
                        Button {
                            query = ""
                            results = []
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(SipTheme.secondaryText)
                        }
                    }
                }
                .padding(12)
                .background(SipTheme.cardSurface)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal)
                .padding(.top, 12)
                .onChange(of: query) { _, newValue in
                    Task {
                        try? await Task.sleep(for: .milliseconds(350))
                        if newValue == query {
                            await performSearch()
                        }
                    }
                }

                // Button that finds cafes right around the user's live GPS location
                Button {
                    Task {
                        locationService.startLiveLocation()
                        isSearching = true
                        results = await locationService.fetchNearbyCafes()
                        isSearching = false
                    }
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "location.viewfinder")
                            .font(.title3)
                            .foregroundStyle(SipTheme.espresso)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Use current location")
                                .font(.subheadline.bold())
                                .foregroundStyle(SipTheme.espresso)
                            Text(locationService.userLocation != nil
                                 ? "GPS locked (±\(Int(locationService.userLocation?.horizontalAccuracy ?? 0)) m) · Find cafes nearby"
                                 : "Acquiring precise GPS fix...")
                                .font(.caption)
                                .foregroundStyle(SipTheme.secondaryText)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundStyle(SipTheme.secondaryText)
                    }
                    .padding()
                    .background(SipTheme.cardSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .padding(.horizontal)

                if isSearching {
                    ProgressView("Finding cafes...")
                        .padding(.top, 30)
                    Spacer()
                } else if !query.isEmpty && results.isEmpty {
                    EmptyStateView(
                        title: "No cafes found",
                        subtitle: "We couldn't find any coffee spot matching \"\(query)\".",
                        buttonTitle: "+ Add a missing cafe"
                    ) {
                        manualCafeName = query
                        showMissingCafeSheet = true
                    }
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 10) {
                            if !results.isEmpty {
                                Text("NEAREST MATCHES")
                                    .font(.caption.bold())
                                    .foregroundStyle(SipTheme.secondaryText)
                                    .padding(.horizontal)
                            }

                            // List of matching cafes sorted from closest to farthest
                            ForEach(results) { item in
                                Button {
                                    handleSelection(item)
                                } label: {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(item.name)
                                                .font(.headline)
                                                .foregroundStyle(SipTheme.espresso)
                                            Text("\(item.address) · \(item.city), \(item.country)")
                                                .font(.caption)
                                                .foregroundStyle(SipTheme.secondaryText)
                                            if let dist = item.distanceMeters {
                                                Text(dist < 1000 ? "\(Int(dist)) m away" : String(format: "%.1f km away", dist / 1000))
                                                    .font(.caption2.bold())
                                                    .foregroundStyle(SipTheme.headerBar)
                                            }
                                        }
                                        Spacer()
                                        Image(systemName: isWishlistMode ? "bookmark.fill" : "chevron.right")
                                            .foregroundStyle(SipTheme.espresso)
                                    }
                                    .padding()
                                    .background(SipTheme.cardSurface)
                                    .clipShape(RoundedRectangle(cornerRadius: 14))
                                }
                                .padding(.horizontal)
                            }

                            // Fallback option if the cafe isn't listed on Apple Maps
                            Button {
                                manualCafeName = query
                                showMissingCafeSheet = true
                            } label: {
                                Label("Add a missing cafe", systemImage: "mappin.and.ellipse")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(SipTheme.espresso)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding()
                                    .background(SipTheme.cardSurface.opacity(0.75))
                                    .clipShape(RoundedRectangle(cornerRadius: 14))
                            }
                            .padding(.horizontal)
                            .padding(.top, 4)
                        }
                    }
                }
            }
            .background(SipTheme.background)
            .navigationTitle(isWishlistMode ? "Add to Wishlist" : "Find a cafe")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear { locationService.startLiveLocation() }
            .onDisappear { locationService.stopLiveLocation() }
            .navigationDestination(item: $selectedCandidate) { candidate in
                VisitFormView(candidate: candidate, existingVisit: nil) {
                    dismiss()
                }
            }
            // Alert prompt for typing a custom cafe name to pin at current GPS coordinates
            .alert("Add a missing cafe", isPresented: $showMissingCafeSheet) {
                TextField("Cafe name", text: $manualCafeName)
                Button("Continue") {
                    guard !manualCafeName.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                    Task {
                        let manual = await locationService.createManualCandidate(name: manualCafeName)
                        handleSelection(manual)
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will pin the cafe at your current GPS coordinates.")
            }
        }
    }

    // Runs the text search through LocationSearchService
    private func performSearch() async {
        isSearching = true
        results = await locationService.searchCafes(query: query)
        isSearching = false
    }

    // Either saves the cafe directly to the wishlist or opens the visit logging form
    private func handleSelection(_ candidate: CafeCandidate) {
        if isWishlistMode {
            _ = CafeRepository.findOrCreateCafe(
                in: modelContext,
                name: candidate.name,
                address: candidate.address,
                city: candidate.city,
                country: candidate.country,
                countryCode: candidate.countryCode,
                latitude: candidate.latitude,
                longitude: candidate.longitude
            )
            try? modelContext.save()
            dismiss()
        } else {
            selectedCandidate = candidate
        }
    }
}

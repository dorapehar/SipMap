import SwiftUI
import SwiftData
import MapKit
import CoreLocation

// Main map screen showing visited cafes as rating-colored pins and a preview card below
struct MapHomeView: View {
    @Query private var cafes: [Cafe]
    @State private var locationService = LocationSearchService()
    @State private var selectedCafe: Cafe?
    @State private var cameraPosition: MapCameraPosition = .automatic
    @State private var showSearchSheet = false
    @State private var showStatsSheet = false
    @State private var selectedVisitForDetail: Visit?
    @State private var userLocation: CLLocation?

    // Filters out wishlist-only cafes so only cafes with at least one logged visit appear on the map
    private var visitedCafes: [Cafe] {
        cafes.filter { !$0.visits.isEmpty }
    }

    // Counts unique non-empty country names across all visited cafes for the header summary
    private var countryCount: Int {
        Set(visitedCafes.map { $0.country.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }).count
    }

    // Legend tiers matching the 1–5 pin colors defined in SipTheme
    private let ratingTiers: [(label: String, color: Color)] = [
        ("5★", SipTheme.pinFiveStar),
        ("4★", SipTheme.pinFourStar),
        ("3★", SipTheme.pinThreeStar),
        ("2★", SipTheme.pinTwoStar),
        ("1★", SipTheme.pinOneStar)
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Top latte header bar with cafe/country totals and the Statistics button
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("SipMap")
                            .font(.title2.bold())
                            .foregroundStyle(.white)
                        Text("\(visitedCafes.count) \(visitedCafes.count == 1 ? "cafe" : "cafes") · \(countryCount) \(countryCount == 1 ? "country" : "countries")")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.85))
                    }
                    Spacer()
                    Button {
                        showStatsSheet = true
                    } label: {
                        Image(systemName: "chart.bar.xaxis")
                            .font(.subheadline.bold())
                            .foregroundStyle(SipTheme.espresso)
                            .frame(width: 38, height: 38)
                            .background(SipTheme.cardElevated)
                            .clipShape(Circle())
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 12)
                .background(SipTheme.headerBar.ignoresSafeArea(edges: .top))

                VStack(spacing: 16) {
                    // Interactive map canvas
                    ZStack(alignment: .bottomTrailing) {
                        Map(
                            position: $cameraPosition,
                            interactionModes: [.pan, .zoom],
                            selection: $selectedCafe
                        ) {
                            UserAnnotation()

                            ForEach(visitedCafes) { cafe in
                                Annotation(cafe.name, coordinate: cafe.coordinate) {
                                    CafePinView(
                                        cafe: cafe,
                                        isSelected: selectedCafe?.id == cafe.id
                                    )
                                    .onTapGesture {
                                        withAnimation { selectedCafe = cafe }
                                    }
                                }
                                .tag(cafe)
                            }
                        }
                        .mapStyle(.standard(elevation: .flat))
                        .frame(maxHeight: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: 18))

                        // Rating legend
                        HStack(spacing: 8) {
                            ForEach(ratingTiers, id: \.label) { tier in
                                HStack(spacing: 3) {
                                    Circle()
                                        .fill(tier.color)
                                        .frame(width: 8, height: 8)
                                    Text(tier.label)
                                        .font(.caption2.bold())
                                }
                            }
                        }
                        .foregroundStyle(SipTheme.espresso)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(SipTheme.cardElevated.opacity(0.95))
                        .clipShape(Capsule())
                        .padding(12)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)

                        // Floating map controls: recenter all pins and quick-add visit
                        VStack(spacing: 10) {
                            Button {
                                withAnimation { cameraPosition = .automatic }
                            } label: {
                                Image(systemName: "scope")
                                    .font(.headline)
                                    .foregroundStyle(SipTheme.espresso)
                                    .frame(width: 42, height: 42)
                                    .background(SipTheme.cardElevated)
                                    .clipShape(Circle())
                                    .shadow(radius: 3)
                            }

                            Button {
                                showSearchSheet = true
                            } label: {
                                Image(systemName: "plus")
                                    .font(.headline)
                                    .foregroundStyle(SipTheme.espresso)
                                    .frame(width: 42, height: 42)
                                    .background(SipTheme.cardElevated)
                                    .clipShape(Circle())
                                    .shadow(radius: 3)
                            }
                        }
                        .padding(12)
                    }
                    .padding(.horizontal)
                    .padding(.top, 14)

                    // Preview card for the currently selected pin (or the first visited cafe by default)
                    if let activeCafe = selectedCafe ?? visitedCafes.first,
                       let latest = activeCafe.latestVisit {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(activeCafe.name)
                                    .font(.title3.bold())
                                    .foregroundStyle(SipTheme.espresso)
                                Spacer()
                                FavoriteHeartButton(cafe: activeCafe)
                            }

                            Text("\(activeCafe.city), \(activeCafe.country) \(activeCafe.countryCode.flagEmoji)")
                                .font(.subheadline)
                                .foregroundStyle(SipTheme.secondaryText)

                            StarRatingRow(rating: latest.overallRating)

                            HStack {
                                Text(latest.date.formatted(date: .abbreviated, time: .omitted))
                                    .font(.caption)
                                    .foregroundStyle(SipTheme.secondaryText)
                                Spacer()
                                Button {
                                    selectedVisitForDetail = latest
                                } label: {
                                    HStack(spacing: 4) {
                                        Text("View visit")
                                        Image(systemName: "arrow.right")
                                    }
                                    .font(.caption.bold())
                                    .foregroundStyle(SipTheme.espresso)
                                }
                            }
                        }
                        .padding()
                        .background(SipTheme.cardElevated)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .padding(.horizontal)
                    }

                    // Primary call-to-action button to search for a cafe and log a new visit
                    Button {
                        showSearchSheet = true
                    } label: {
                        Label("Add a visit", systemImage: "plus")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .background(SipTheme.espresso)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 12)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .background(SipTheme.background)
            .onAppear {
                locationService.startLiveLocation()
                userLocation = locationService.userLocation
            }
            .onDisappear { locationService.stopLiveLocation() }
            .onChange(of: locationService.userLocation) { _, newValue in
                userLocation = newValue
            }
            .navigationDestination(item: $selectedVisitForDetail) { visit in
                VisitDetailView(visit: visit)
            }
            .sheet(isPresented: $showSearchSheet) {
                CafeSearchView(isWishlistMode: false)
            }
            .sheet(isPresented: $showStatsSheet) {
                StatsView()
            }
        }
    }
}

// Custom coffee-cup map pin colored by the cafe's average rating, with a city/country pill when selected
struct CafePinView: View {
    let cafe: Cafe
    let isSelected: Bool

    private var pinColor: Color {
        SipTheme.pinColor(forRating: cafe.averageRating)
    }

    var body: some View {
        VStack(spacing: 2) {
            Image(systemName: "cup.and.saucer.fill")
                .font(.system(size: isSelected ? 16 : 13))
                .foregroundStyle(.white)
                .padding(isSelected ? 10 : 8)
                .background(isSelected ? SipTheme.espresso : pinColor)
                .clipShape(Circle())
                .overlay(Circle().stroke(.white, lineWidth: 2))
                .shadow(radius: 3)

            if isSelected {
                Text("\(cafe.city), \(cafe.country)")
                    .font(.caption2.bold())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(SipTheme.cardElevated)
                    .foregroundStyle(SipTheme.espresso)
                    .clipShape(Capsule())
                    .shadow(radius: 2)
            }
        }
    }
}

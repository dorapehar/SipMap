import SwiftUI
import Pow

// Empty screen shown when a list or search has nothing to display
struct EmptyStateView: View {
    let title: String
    let subtitle: String
    let buttonTitle: String
    let action: () -> Void

    @State private var isSteaming = false

    var body: some View {
        VStack(spacing: 16) {
            // Empty-state coffee cup badge with a gentle repeating pulse
            ZStack {
                Circle()
                    .fill(SipTheme.cardSurface)
                    .frame(width: 96, height: 96)

                Image(systemName: "cup.and.saucer.fill")
                    .font(.system(size: 36, weight: .light))
                    .foregroundStyle(SipTheme.espresso)
                    .symbolEffect(.pulse.byLayer, options: .repeating, value: isSteaming)
            }
            .onAppear { isSteaming = true }

            Text(title)
                .font(.title3.bold())
                .foregroundStyle(SipTheme.espresso)

            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(SipTheme.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            Button(action: action) {
                Text(buttonTitle)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(SipTheme.espresso)
                    .padding(.horizontal, 28)
                    .padding(.vertical, 12)
                    .background(SipTheme.cardSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(SipTheme.espresso.opacity(0.4), lineWidth: 1)
                    )
            }
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(SipTheme.background)
    }
}

// Heart toggle for favoriting a cafe with a Pow spray effect
struct FavoriteHeartButton: View {
    @Bindable var cafe: Cafe

    var body: some View {
        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                cafe.isFavorite.toggle()
            }
        } label: {
            Image(systemName: cafe.isFavorite ? "heart.fill" : "heart")
                .font(.title3)
                .foregroundStyle(cafe.isFavorite ? Color.red.opacity(0.85) : SipTheme.espresso)
                .changeEffect(.spray(origin: UnitPoint.center) {
                    Image(systemName: "heart.fill")
                        .foregroundStyle(.red)
                }, value: cafe.isFavorite)
        }
        .buttonStyle(.plain)
    }
}

// Tappable 1-5 star rating input used in the visit form
struct StarRatingPicker: View {
    @Binding var rating: Int
    var maxRating: Int = 5

    var body: some View {
        HStack(spacing: 6) {
            ForEach(1...maxRating, id: \.self) { star in
                Image(systemName: star <= rating ? "star.fill" : "star")
                    .font(.body)
                    .foregroundStyle(star <= rating ? SipTheme.espresso : SipTheme.secondaryText.opacity(0.4))
                    .onTapGesture {
                        rating = star
                    }
            }
        }
    }
}

// Read-only star row used on cards and detail screens
struct StarRatingRow: View {
    let rating: Int

    var body: some View {
        HStack(spacing: 2) {
            ForEach(1...5, id: \.self) { index in
                Image(systemName: index <= rating ? "star.fill" : "star")
                    .font(.caption)
                    .foregroundStyle(SipTheme.espresso)
            }
        }
    }
}

// Card showing one visit in the Visits and Favorites tabs
struct VisitRowCard: View {
    let visit: Visit

    // Combines ordered item names into one line
    private var itemsSummary: String {
        visit.items.map(\.name).joined(separator: " + ")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(visit.cafe?.name ?? "Cafe")
                    .font(.title3.bold())
                    .foregroundStyle(SipTheme.espresso)
                Spacer()
                if let cafe = visit.cafe {
                    FavoriteHeartButton(cafe: cafe)
                }
            }

            if let cafe = visit.cafe {
                Text("\(cafe.city), \(cafe.country) \(cafe.countryCode.flagEmoji)")
                    .font(.caption)
                    .foregroundStyle(SipTheme.secondaryText)
            }

            HStack(spacing: 8) {
                StarRatingRow(rating: visit.overallRating)
                Text(visit.date.formatted(.dateTime.day().month(.abbreviated).hour().minute()))
                    .font(.caption2.bold())
                    .foregroundStyle(SipTheme.secondaryText)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(SipTheme.secondaryText)
            }

            if !itemsSummary.isEmpty {
                Text(itemsSummary)
                    .font(.caption)
                    .foregroundStyle(SipTheme.espresso)
                    .lineLimit(1)
            }
        }
        .padding()
        .background(SipTheme.cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

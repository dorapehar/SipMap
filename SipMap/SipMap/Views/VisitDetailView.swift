import SwiftUI
import SwiftData

// Shows full details for a single cafe visit, with options to favorite, edit, or delete
struct VisitDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Bindable var visit: Visit
    @State private var showEditSheet = false
    @State private var showDeleteConfirm = false
    @State private var isDeleting = false

    var body: some View {
        Group {
            // Prevents SwiftData from reading deleted properties while the view dismisses
            if isDeleting || visit.isDeleted || visit.modelContext == nil {
                Color(SipTheme.background)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        // Cafe title and location subtitle
                        VStack(alignment: .leading, spacing: 4) {
                            Text(visit.cafe?.name ?? "Cafe")
                                .font(.largeTitle.bold())
                                .foregroundStyle(SipTheme.espresso)

                            if let cafe = visit.cafe {
                                Text("\(cafe.city), \(cafe.country) \(cafe.countryCode.flagEmoji)")
                                    .font(.subheadline)
                                    .foregroundStyle(SipTheme.secondaryText)
                            }
                        }

                        // Overall star rating and visit timestamp
                        HStack {
                            StarRatingRow(rating: visit.overallRating)
                            Text(String(format: "%.1f", Double(visit.overallRating)))
                                .font(.subheadline.bold())
                                .foregroundStyle(SipTheme.espresso)
                            Spacer()
                            Text(visit.date.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption)
                                .foregroundStyle(SipTheme.secondaryText)
                        }

                        // Horizontal photo strip skipping any deleted SwiftData photo objects
                        let validPhotos = visit.photos.filter { !$0.isDeleted && $0.modelContext != nil }
                        if !validPhotos.isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 12) {
                                    ForEach(validPhotos) { photo in
                                        if let uiImage = UIImage(data: photo.data) {
                                            Image(uiImage: uiImage)
                                                .resizable()
                                                .scaledToFill()
                                                .frame(width: 240, height: 180)
                                                .clipShape(RoundedRectangle(cornerRadius: 14))
                                        }
                                    }
                                }
                            }
                        }

                        // List of ordered drinks and food items with individual star ratings
                        if !visit.items.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("ON THE TABLE")
                                    .font(.caption.bold())
                                    .foregroundStyle(SipTheme.secondaryText)

                                ForEach(visit.items) { item in
                                    HStack {
                                        Image(systemName: item.kind.icon)
                                            .font(.title3)
                                            .foregroundStyle(SipTheme.espresso)
                                            .frame(width: 28)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(item.name)
                                                .font(.subheadline.bold())
                                                .foregroundStyle(SipTheme.espresso)
                                            Text(item.kind.rawValue)
                                                .font(.caption)
                                                .foregroundStyle(SipTheme.secondaryText)
                                        }
                                        Spacer()
                                        StarRatingRow(rating: item.rating)
                                    }
                                }
                            }
                        }

                        // Tasting note card shown only if the user wrote a note
                        if !visit.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            VStack(spacing: 8) {
                                Text("A NOTE TO REMEMBER")
                                    .font(.caption2.bold())
                                    .foregroundStyle(SipTheme.secondaryText)
                                Text("“\(visit.note)”")
                                    .font(.body)
                                    .foregroundStyle(SipTheme.espresso)
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(SipTheme.cardElevated)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                        }

                        // Street address and GPS coordinates card
                        if let cafe = visit.cafe {
                            HStack {
                                Image(systemName: "mappin.and.ellipse")
                                    .foregroundStyle(SipTheme.espresso)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(cafe.address.isEmpty ? cafe.city : cafe.address)
                                        .font(.caption.bold())
                                        .foregroundStyle(SipTheme.espresso)
                                    Text(String(format: "%.4f° N, %.4f° E · %@", cafe.latitude, cafe.longitude, cafe.country))
                                        .font(.caption2)
                                        .foregroundStyle(SipTheme.secondaryText)
                                }
                                Spacer()
                            }
                            .padding()
                            .background(SipTheme.cardSurface)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                        }

                        // Bottom action buttons: Favorite toggle, Edit sheet, and Delete confirmation
                        HStack(spacing: 10) {
                            if let cafe = visit.cafe {
                                Button {
                                    withAnimation {
                                        cafe.isFavorite.toggle()
                                        try? modelContext.save()
                                    }
                                } label: {
                                    Label("Favorite", systemImage: cafe.isFavorite ? "heart.fill" : "heart")
                                        .font(.subheadline.bold())
                                        .foregroundStyle(SipTheme.espresso)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 12)
                                        .background(SipTheme.cardSurface)
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                }
                            }

                            Button {
                                showEditSheet = true
                            } label: {
                                Label("Edit", systemImage: "square.and.pencil")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(SipTheme.espresso)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(SipTheme.cardSurface)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                            }

                            Button {
                                showDeleteConfirm = true
                            } label: {
                                Label("Delete", systemImage: "trash")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(.red)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(SipTheme.cardSurface)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                        }
                    }
                    .padding()
                }
            }
        }
        .background(SipTheme.background)
        .navigationTitle("Visit details")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showEditSheet) {
            NavigationStack {
                VisitFormView(candidate: nil, existingVisit: visit)
            }
        }
        .alert("Delete this visit?", isPresented: $showDeleteConfirm) {
            Button("Delete Visit", role: .destructive) {
                deleteVisitSafely()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will permanently remove your visit log for \(visit.cafe?.name ?? "this cafe"), including all photos and notes.")
        }
    }

    // Clears photos first to avoid SwiftData fault crashes, deletes the visit, and removes empty cafes
    private func deleteVisitSafely() {
        isDeleting = true
        let parentCafe = visit.cafe
        let photosToDelete = visit.photos
        visit.photos = []

        for photo in photosToDelete {
            modelContext.delete(photo)
        }

        modelContext.delete(visit)

        if let parentCafe {
            let remainingVisits = parentCafe.visits.filter { $0.id != visit.id && !$0.isDeleted }
            if remainingVisits.isEmpty && !parentCafe.isWishlist {
                modelContext.delete(parentCafe)
            }
        }

        try? modelContext.save()
        dismiss()
    }
}

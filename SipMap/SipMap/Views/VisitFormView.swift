import SwiftUI
import SwiftData
import PhotosUI
import Pow
import ConfettiSwiftUI

// Form screen used for both logging a new cafe visit and editing an existing one
struct VisitFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var existingVisits: [Visit]

    let candidate: CafeCandidate?
    let existingVisit: Visit?
    var onSaved: (() -> Void)?

    @State private var date: Date = .now
    @State private var items: [OrderItem] = []
    @State private var overallRating: Int = 0
    @State private var note: String = ""
    @State private var photoDatas: [Data] = []
    @State private var selectedPickerItems: [PhotosPickerItem] = []

    @State private var showAddItemSheet = false
    @State private var newItemName = ""
    @State private var newItemKind: OrderKind = .drink
    @State private var newItemRating = 5

    @State private var showValidationError = false
    @State private var showDiscardAlert = false
    @State private var saveTrigger = false
    @State private var confettiCounter = 0

    // Shows the cafe name and city/country at the top of the form
    private var headerSubtitle: String {
        if let cafe = existingVisit?.cafe {
            return "\(cafe.name) - \(cafe.city), \(cafe.country)"
        } else if let candidate {
            return "\(candidate.name) - \(candidate.city), \(candidate.country)"
        }
        return ""
    }

    // Checks if the user entered anything so we can warn before discarding
    private var hasUnsavedChanges: Bool {
        overallRating > 0 || !note.isEmpty || !items.isEmpty || !photoDatas.isEmpty
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Validation banner if the user tries to save without choosing an overall star rating
                if showValidationError {
                    HStack {
                        Image(systemName: "exclamationmark.circle.fill")
                        Text("Please rate your overall experience")
                            .font(.subheadline.bold())
                    }
                    .foregroundStyle(.red)
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.red.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(.red, lineWidth: 1))
                }

                Text(headerSubtitle)
                    .font(.subheadline.bold())
                    .foregroundStyle(SipTheme.espresso)

                // Date and Time
                VStack(alignment: .leading, spacing: 8) {
                    Text("Date and time")
                        .font(.subheadline.bold())
                        .foregroundStyle(SipTheme.espresso)
                    HStack {
                        DatePicker("Date", selection: $date, displayedComponents: .date)
                            .labelsHidden()
                        Spacer()
                        DatePicker("Time", selection: $date, displayedComponents: .hourAndMinute)
                            .labelsHidden()
                    }
                    .padding(10)
                    .background(SipTheme.cardElevated)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .padding()
                .background(SipTheme.cardSurface)
                .clipShape(RoundedRectangle(cornerRadius: 14))

                // Order Items
                VStack(alignment: .leading, spacing: 10) {
                    Text("Order items")
                        .font(.subheadline.bold())
                        .foregroundStyle(SipTheme.espresso)

                    ForEach(items) { item in
                        HStack {
                            Image(systemName: item.kind.icon)
                                .foregroundStyle(SipTheme.secondaryText)
                            Text(item.name)
                                .font(.subheadline)
                                .foregroundStyle(SipTheme.espresso)
                            Spacer()
                            Text("\(item.rating) / 5")
                                .font(.subheadline.bold())
                                .foregroundStyle(SipTheme.espresso)
                            Image(systemName: "star.fill")
                                .font(.caption)
                                .foregroundStyle(SipTheme.espresso)
                        }
                        .padding(12)
                        .background(SipTheme.cardElevated)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    .onDelete { items.remove(atOffsets: $0) }

                    Button {
                        newItemName = ""
                        newItemKind = .drink
                        newItemRating = 5
                        showAddItemSheet = true
                    } label: {
                        Label("Add item", systemImage: "plus")
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(SipTheme.espresso)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                }
                .padding()
                .background(SipTheme.cardSurface)
                .clipShape(RoundedRectangle(cornerRadius: 14))

                // Overall Rating
                VStack(alignment: .leading, spacing: 8) {
                    Text("Overall rating")
                        .font(.subheadline.bold())
                        .foregroundStyle(showValidationError && overallRating == 0 ? .red : SipTheme.espresso)

                    HStack {
                        Text(overallRating == 0 ? "Select a rating for this cafe" : "The cafe, overall \(overallRating) / 5")
                            .font(.subheadline)
                            .foregroundStyle(overallRating == 0 ? SipTheme.secondaryText : SipTheme.espresso)
                        Spacer()
                        StarRatingPicker(rating: $overallRating)
                    }
                    .padding(12)
                    .background(SipTheme.cardElevated)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(showValidationError && overallRating == 0 ? Color.red : Color.clear, lineWidth: 1.5)
                    )
                }
                .padding()
                .background(SipTheme.cardSurface)
                .clipShape(RoundedRectangle(cornerRadius: 14))

                // Personal Note
                VStack(alignment: .leading, spacing: 8) {
                    Text("Note")
                        .font(.subheadline.bold())
                        .foregroundStyle(SipTheme.espresso)
                    TextField("Slow Sunday light, a perfect flat white...", text: $note, axis: .vertical)
                        .lineLimit(3...6)
                        .padding(12)
                        .background(SipTheme.cardElevated)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .padding()
                .background(SipTheme.cardSurface)
                .clipShape(RoundedRectangle(cornerRadius: 14))

                // Photos (max 5, 1600px downscale)
                VStack(alignment: .leading, spacing: 10) {
                    Text("Photos")
                        .font(.subheadline.bold())
                        .foregroundStyle(SipTheme.espresso)

                    // Horizontal strip of selected photo thumbnails with delete buttons
                    if !photoDatas.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(Array(photoDatas.enumerated()), id: \.offset) { index, data in
                                    if let uiImage = UIImage(data: data) {
                                        ZStack(alignment: .topTrailing) {
                                            Image(uiImage: uiImage)
                                                .resizable()
                                                .scaledToFill()
                                                .frame(width: 90, height: 90)
                                                .clipShape(RoundedRectangle(cornerRadius: 10))

                                            Button {
                                                photoDatas.remove(at: index)
                                            } label: {
                                                Image(systemName: "xmark.circle.fill")
                                                    .foregroundStyle(.white, SipTheme.espresso)
                                            }
                                            .padding(4)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Multi-photo picker that compresses each selected image before storing
                    PhotosPicker(
                        selection: $selectedPickerItems,
                        maxSelectionCount: max(1, 5 - photoDatas.count),
                        matching: .images
                    ) {
                        VStack(spacing: 6) {
                            Image(systemName: "photo.on.rectangle")
                                .font(.title2)
                            Text("Choose from photo library")
                                .font(.subheadline.bold())
                            Text("Optional (up to 5 photos)")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.75))
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                        .background(SipTheme.espresso)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .disabled(photoDatas.count >= 5)
                    .onChange(of: selectedPickerItems) { _, newItems in
                        Task {
                            for item in newItems {
                                if let raw = try? await item.loadTransferable(type: Data.self),
                                   let compressed = ImageProcessor.downscaleAndCompress(data: raw),
                                   photoDatas.count < 5 {
                                    photoDatas.append(compressed)
                                }
                            }
                            selectedPickerItems = []
                        }
                    }
                }
                .padding()
                .background(SipTheme.cardSurface)
                .clipShape(RoundedRectangle(cornerRadius: 14))

                // Save button with a Pow pulse animation
                Button {
                    saveVisit()
                } label: {
                    Text(existingVisit == nil ? "Save visit" : "Update visit")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(SipTheme.espresso)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .changeEffect(.pulse(shape: RoundedRectangle(cornerRadius: 14), count: 2), value: saveTrigger)
                }
                .padding(.top, 6)
            }
            .padding()
        }
        .background(SipTheme.background)
        .navigationTitle(existingVisit == nil ? "Add visit" : "Edit visit")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("< Back") {
                    if hasUnsavedChanges && existingVisit == nil {
                        showDiscardAlert = true
                    } else {
                        dismiss()
                    }
                }
                .foregroundStyle(SipTheme.espresso)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Cancel") {
                    if hasUnsavedChanges {
                        showDiscardAlert = true
                    } else {
                        dismiss()
                    }
                }
                .foregroundStyle(SipTheme.espresso)
            }
        }
        .alert("Discard unsaved visit?", isPresented: $showDiscardAlert) {
            Button("Keep Editing", role: .cancel) {}
            Button("Discard", role: .destructive) {
                dismiss()
            }
        } message: {
            Text("If you go back now, your notes and ratings for this visit will be lost.")
        }
        // Modal sheet for adding a drink or food item with its own rating
        .sheet(isPresented: $showAddItemSheet) {
            NavigationStack {
                Form {
                    Picker("Type", selection: $newItemKind) {
                        ForEach(OrderKind.allCases) { kind in
                            Text(kind.rawValue).tag(kind)
                        }
                    }
                    .pickerStyle(.segmented)

                    TextField("Item name (e.g., Flat White, Lemon Tart)", text: $newItemName)

                    HStack {
                        Text("Rating")
                        Spacer()
                        StarRatingPicker(rating: $newItemRating)
                    }
                }
                .navigationTitle("Add Order Item")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { showAddItemSheet = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Add") {
                            let trimmed = newItemName.trimmingCharacters(in: .whitespaces)
                            if !trimmed.isEmpty {
                                items.append(OrderItem(name: trimmed, kind: newItemKind, rating: newItemRating))
                                showAddItemSheet = false
                            }
                        }
                    }
                }
            }
            .presentationDetents([.medium])
        }
        .confettiCannon(trigger: $confettiCounter, num: 45, radius: 350)
        // Pre-populates form fields when editing an existing visit
        .onAppear {
            if let visit = existingVisit {
                date = visit.date
                items = visit.items
                overallRating = visit.overallRating
                note = visit.note
                photoDatas = visit.photos.map(\.data)
            }
        }
    }

    // Validates the rating, saves or updates the SwiftData visit, and fires confetti for new countries
    private func saveVisit() {
        guard overallRating >= 1 else {
            withAnimation { showValidationError = true }
            return
        }
        showValidationError = false
        saveTrigger.toggle()

        let previousCountries = Set(existingVisits.compactMap { $0.cafe?.country.lowercased() }.filter { !$0.isEmpty })

        if let visit = existingVisit {
            visit.date = date
            visit.overallRating = overallRating
            visit.note = note
            visit.items = items
            visit.photos = photoDatas.map { VisitPhoto(data: $0) }
            try? modelContext.save()
            dismiss()
        } else if let candidate {
            let cafe = CafeRepository.findOrCreateCafe(
                in: modelContext,
                name: candidate.name,
                address: candidate.address,
                city: candidate.city,
                country: candidate.country,
                countryCode: candidate.countryCode,
                latitude: candidate.latitude,
                longitude: candidate.longitude
            )

            let newVisit = Visit(
                date: date,
                overallRating: overallRating,
                note: note,
                items: items,
                photos: photoDatas.map { VisitPhoto(data: $0) },
                cafe: cafe
            )
            modelContext.insert(newVisit)
            try? modelContext.save()

            // Celebrate with confetti if this is the user's first visit in this country
            let isNewCountry = !candidate.country.isEmpty && !previousCountries.contains(candidate.country.lowercased())
            if isNewCountry {
                confettiCounter += 1
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                    onSaved?()
                    dismiss()
                }
            } else {
                onSaved?()
                dismiss()
            }
        }
    }
}

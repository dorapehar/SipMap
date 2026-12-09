import Foundation
import SwiftData

// Distinguishes between drinks and food items ordered during a visit
enum OrderKind: String, Codable, CaseIterable, Identifiable {
    case drink = "Drink"
    case food = "Food"
    var id: String { rawValue }
    var icon: String { self == .drink ? "cup.and.saucer.fill" : "fork.knife" }
}

// Single menu item stored inside a visit's order list
struct OrderItem: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var kind: OrderKind
    var rating: Int
}


@Model
final class VisitPhoto {
    @Attribute(.externalStorage) var data: Data
    var createdAt: Date

    init(data: Data, createdAt: Date = .now) {
        self.data = data
        self.createdAt = createdAt
    }
}

// SwiftData model representing one logged visit to a cafe
@Model
final class Visit {
    var id: UUID
    var date: Date
    var overallRating: Int
    var note: String
    var items: [OrderItem]

    // Deleting a visit automatically deletes its attached photos
    @Relationship(deleteRule: .cascade)
    var photos: [VisitPhoto] = []

    var cafe: Cafe?

    init(
        id: UUID = UUID(),
        date: Date = .now,
        overallRating: Int = 0,
        note: String = "",
        items: [OrderItem] = [],
        photos: [VisitPhoto] = [],
        cafe: Cafe? = nil
    ) {
        self.id = id
        self.date = date
        self.overallRating = overallRating
        self.note = note
        self.items = items
        self.photos = photos
        self.cafe = cafe
    }
}

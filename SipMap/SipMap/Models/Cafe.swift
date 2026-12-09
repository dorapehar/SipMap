import Foundation
import SwiftData
import CoreLocation

// SwiftData model representing a visited or wishlisted cafe
@Model
final class Cafe {
    var id: UUID
    var name: String
    var address: String
    var city: String
    var country: String
    var countryCode: String
    var latitude: Double
    var longitude: Double
    var isFavorite: Bool

    // Deleting a cafe automatically deletes all of its visits
    @Relationship(deleteRule: .cascade, inverse: \Visit.cafe)
    var visits: [Visit] = []

    init(
        id: UUID = UUID(),
        name: String,
        address: String,
        city: String,
        country: String,
        countryCode: String,
        latitude: Double,
        longitude: Double,
        isFavorite: Bool = false
    ) {
        self.id = id
        self.name = name
        self.address = address
        self.city = city
        self.country = country
        self.countryCode = countryCode
        self.latitude = latitude
        self.longitude = longitude
        self.isFavorite = isFavorite
    }

    // Converts stored lat/lon doubles into a MapKit-ready coordinate
    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    // Returns visits ordered from newest to oldest
    var sortedVisits: [Visit] {
        visits.sorted { $0.date > $1.date }
    }

    var latestVisit: Visit? {
        sortedVisits.first
    }

    // Calculates the average star rating across all logged visits
    var averageRating: Double {
        guard !visits.isEmpty else { return 0 }
        let total = visits.reduce(0) { $0 + $1.overallRating }
        return Double(total) / Double(visits.count)
    }

    // A cafe with no logged visits yet is treated as a wishlist item
    var isWishlist: Bool {
        visits.isEmpty
    }
}

// Helper for saving cafes without creating duplicate pins for the same spot
enum CafeRepository {
    // Reuses an existing cafe if the name matches and it's within 50 meters, otherwise creates a new one
    static func findOrCreateCafe(
        in context: ModelContext,
        name: String,
        address: String,
        city: String,
        country: String,
        countryCode: String,
        latitude: Double,
        longitude: Double
    ) -> Cafe {
        let descriptor = FetchDescriptor<Cafe>()
        let existingCafes = (try? context.fetch(descriptor)) ?? []
        let targetLocation = CLLocation(latitude: latitude, longitude: longitude)
        let normalizedName = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        if let match = existingCafes.first(where: { cafe in
            let sameName = cafe.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == normalizedName
            let distance = CLLocation(latitude: cafe.latitude, longitude: cafe.longitude).distance(from: targetLocation)
            return sameName && distance <= 50.0
        }) {
            return match
        }

        let newCafe = Cafe(
            name: name,
            address: address,
            city: city,
            country: country,
            countryCode: countryCode,
            latitude: latitude,
            longitude: longitude
        )
        context.insert(newCafe)
        return newCafe
    }
}

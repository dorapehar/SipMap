import Foundation
import MapKit
import CoreLocation
import UIKit

// Temporary model holding cafe details from MapKit before it gets saved to SwiftData
struct CafeCandidate: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let address: String
    let city: String
    let country: String
    let countryCode: String
    let latitude: Double
    let longitude: Double
    let distanceMeters: CLLocationDistance?

    // Builds a candidate from a MapKit search result and calculates distance from the user
    init(mapItem: MKMapItem, userLocation: CLLocation?) {
        self.name = mapItem.name ?? "Unknown Cafe"
        let placemark = mapItem.placemark
        self.address = [placemark.thoroughfare, placemark.subThoroughfare]
            .compactMap { $0 }
            .joined(separator: " ")
        self.city = placemark.locality ?? placemark.administrativeArea ?? ""
        self.country = placemark.country ?? ""
        self.countryCode = placemark.isoCountryCode ?? ""
        self.latitude = placemark.coordinate.latitude
        self.longitude = placemark.coordinate.longitude

        if let userLocation {
            let itemLoc = CLLocation(latitude: latitude, longitude: longitude)
            self.distanceMeters = userLocation.distance(from: itemLoc)
        } else {
            self.distanceMeters = nil
        }
    }

    // Builds a candidate manually when a cafe isn't listed on Apple Maps
    init(name: String, address: String, city: String, country: String, countryCode: String, coordinate: CLLocationCoordinate2D) {
        self.name = name
        self.address = address
        self.city = city
        self.country = country
        self.countryCode = countryCode
        self.latitude = coordinate.latitude
        self.longitude = coordinate.longitude
        self.distanceMeters = 0
    }
}

// Handles live GPS tracking and Apple Maps cafe searches
@Observable
final class LocationSearchService: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    var userLocation: CLLocation?
    var authorizationStatus: CLAuthorizationStatus = .notDetermined

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        manager.distanceFilter = 5
        authorizationStatus = manager.authorizationStatus
    }

    // Requests permission and starts receiving GPS updates
    func startLiveLocation() {
        manager.requestWhenInUseAuthorization()
        if authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways {
            manager.startUpdatingLocation()
        }
    }

    func stopLiveLocation() {
        manager.stopUpdatingLocation()
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        if authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways {
            manager.startUpdatingLocation()
        }
    }

    // Keeps the most accurate or most recent valid GPS reading
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let latest = locations.last, latest.horizontalAccuracy >= 0 else { return }
        if userLocation == nil || latest.horizontalAccuracy <= (userLocation?.horizontalAccuracy ?? 100) || latest.timestamp.timeIntervalSinceNow > -10 {
            userLocation = latest
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("Location error: \(error.localizedDescription)")
    }

    // Searches Apple Maps for cafes and bakeries matching the user's text query
    func searchCafes(query: String) async -> [CafeCandidate] {
        guard !query.trimmingCharacters(in: .whitespaces).isEmpty else { return [] }
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query
        request.pointOfInterestFilter = MKPointOfInterestFilter(including: [.cafe, .bakery])
        if let loc = userLocation {
            request.region = MKCoordinateRegion(center: loc.coordinate, latitudinalMeters: 15_000, longitudinalMeters: 15_000)
        }

        do {
            let response = try await MKLocalSearch(request: request).start()
            return response.mapItems
                .map { CafeCandidate(mapItem: $0, userLocation: userLocation) }
                .sorted { ($0.distanceMeters ?? .greatestFiniteMagnitude) < ($1.distanceMeters ?? .greatestFiniteMagnitude) }
        } catch {
            return []
        }
    }

    // Looks for cafes around the user's current GPS spot
    func fetchNearbyCafes() async -> [CafeCandidate] {
        guard let loc = userLocation else { return [] }

        // First search tightly within 75 meters for the exact cafe you are sitting in
        let tightRequest = MKLocalPointsOfInterestRequest(center: loc.coordinate, radius: 75)
        tightRequest.pointOfInterestFilter = MKPointOfInterestFilter(including: [.cafe, .bakery])

        if let tightResponse = try? await MKLocalSearch(request: tightRequest).start(),
           !tightResponse.mapItems.isEmpty {
            return tightResponse.mapItems
                .map { CafeCandidate(mapItem: $0, userLocation: loc) }
                .sorted { ($0.distanceMeters ?? 0) < ($1.distanceMeters ?? 0) }
        }

        // Fallback to 250 meters if nothing is within 75 meters
        let widerRequest = MKLocalPointsOfInterestRequest(center: loc.coordinate, radius: 250)
        widerRequest.pointOfInterestFilter = MKPointOfInterestFilter(including: [.cafe, .bakery])

        do {
            let response = try await MKLocalSearch(request: widerRequest).start()
            return response.mapItems
                .map { CafeCandidate(mapItem: $0, userLocation: loc) }
                .sorted { ($0.distanceMeters ?? 0) < ($1.distanceMeters ?? 0) }
        } catch {
            return []
        }
    }

    // Pins a custom cafe name at the user's current coordinates and looks up its street address
    func createManualCandidate(name: String) async -> CafeCandidate {
        let coord = userLocation?.coordinate ?? CLLocationCoordinate2D(latitude: 42.6412, longitude: 18.1083)
        let loc = CLLocation(latitude: coord.latitude, longitude: coord.longitude)
        if let placemark = try? await CLGeocoder().reverseGeocodeLocation(loc).first {
            let street = [placemark.thoroughfare, placemark.subThoroughfare].compactMap { $0 }.joined(separator: " ")
            return CafeCandidate(
                name: name,
                address: street.isEmpty ? "Pinned Location" : street,
                city: placemark.locality ?? "",
                country: placemark.country ?? "",
                countryCode: placemark.isoCountryCode ?? "",
                coordinate: coord
            )
        }
        return CafeCandidate(name: name, address: "Pinned Location", city: "", country: "", countryCode: "", coordinate: coord)
    }
}

// Resizes and compresses visit photos so SwiftData storage stays fast and lightweight
enum ImageProcessor {
    static func downscaleAndCompress(data: Data, maxDimension: CGFloat = 1600, quality: CGFloat = 0.78) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        let size = image.size
        let maxSide = max(size.width, size.height)

        let targetSize: CGSize
        if maxSide > maxDimension {
            let scale = maxDimension / maxSide
            targetSize = CGSize(width: size.width * scale, height: size.height * scale)
        } else {
            targetSize = size
        }

        let renderer = UIGraphicsImageRenderer(size: targetSize)
        let resized = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: targetSize))
        }
        return resized.jpegData(compressionQuality: quality)
    }
}

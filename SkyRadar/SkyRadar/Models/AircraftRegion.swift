import Foundation
import CoreLocation

enum AircraftRegion: String, CaseIterable, Codable {
    case kazakhstan = "Kazakhstan"
    case switzerland = "Switzerland"
    case europe = "Europe"
    case asia = "Asia"
    case usa = "USA"
    case worldwide = "Worldwide"

    var bounds: (south: Double, west: Double, north: Double, east: Double)? {
        switch self {
        case .kazakhstan: return (40.5, 46.4, 55.5, 87.4)
        case .switzerland: return (45.8389, 5.9962, 47.8229, 10.5226)
        case .europe: return (35, -25, 71, 45)
        case .asia: return (5, 45, 82, 180)
        case .usa: return (24.4, -125, 49.5, -66.9)
        case .worldwide: return nil
        }
    }

    var queryItems: [URLQueryItem] {
        guard let bounds else { return [] }
        return [
            URLQueryItem(name: "lamin", value: String(bounds.south)),
            URLQueryItem(name: "lomin", value: String(bounds.west)),
            URLQueryItem(name: "lamax", value: String(bounds.north)),
            URLQueryItem(name: "lomax", value: String(bounds.east))
        ]
    }

    func contains(_ coordinate: CLLocationCoordinate2D) -> Bool {
        guard let bounds else { return true }
        return (bounds.south...bounds.north).contains(coordinate.latitude)
            && (bounds.west...bounds.east).contains(coordinate.longitude)
    }
}

import Foundation
import CoreLocation

struct Aircraft: Codable, Equatable {
    let icao24: String
    let callsign: String?
    let originCountry: String?
    let timePosition: Double?
    let lastContact: Double?
    let longitude: Double?
    let latitude: Double?
    let barometricAltitude: Double?
    let onGround: Bool?
    let velocity: Double?
    let trueTrack: Double?
    let verticalRate: Double?
    let geometricAltitude: Double?

    var name: String {
        guard let callsign, !callsign.isEmpty else { return "Unknown callsign" }
        return callsign
    }

    var country: String { originCountry ?? "Unknown country" }
    var knots: Double? { velocity.map { $0 * 1.94384449 } }
    var kilometersPerHour: Double? { velocity.map { $0 * 3.6 } }
    var feet: Double? { barometricAltitude.map { $0 * 3.2808399 } }
    var contactDate: Date? { lastContact.map(Date.init(timeIntervalSince1970:)) }

    var coordinate: CLLocationCoordinate2D? {
        guard let latitude, let longitude else { return nil }
        let point = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        return CLLocationCoordinate2DIsValid(point) ? point : nil
    }

    var status: AircraftStatus {
        switch onGround {
        case true?: return .ground
        case false?: return .airborne
        case nil: return .unknown
        }
    }

    var activity: VerticalActivity {
        guard let verticalRate else { return .unknown }
        if verticalRate > 0 { return .climbing }
        if verticalRate < 0 { return .descending }
        return .level
    }

    func matches(_ query: String) -> Bool {
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty || [callsign ?? "", icao24, originCountry ?? ""]
            .contains { $0.localizedCaseInsensitiveContains(text) }
    }
}

enum AircraftStatus: String {
    case airborne = "Airborne"
    case ground = "On Ground"
    case unknown = "Unknown"
}

enum VerticalActivity: String, CaseIterable {
    case climbing = "Climbing"
    case descending = "Descending"
    case level = "Level Flight"
    case unknown = "Unknown"
}

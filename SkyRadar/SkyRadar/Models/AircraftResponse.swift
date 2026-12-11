import Foundation

struct AircraftResponse: Decodable {
    let time: Double
    let aircraft: [Aircraft]

    private enum CodingKeys: String, CodingKey {
        case time, states
    }

    init(from decoder: Decoder) throws {
        let response = try decoder.container(keyedBy: CodingKeys.self)
        time = try response.decode(Double.self, forKey: .time)
        aircraft = try response.decodeIfPresent([StateVector].self, forKey: .states)?.map(\.aircraft) ?? []
    }
}

// The wire format is positional. The cached format uses named Codable fields.
private struct StateVector: Decodable {
    let aircraft: Aircraft

    init(from decoder: Decoder) throws {
        var row = try decoder.unkeyedContainer()
        let identifier = try row.decode(String.self).lowercased()
        let callsign = try row.optional(String.self)?.trimmingCharacters(in: .whitespacesAndNewlines)
        let country = try row.optional(String.self)
        let timePosition = try row.optional(Double.self)
        let lastContact = try row.optional(Double.self)
        let longitude = try row.optional(Double.self)
        let latitude = try row.optional(Double.self)
        let barometricAltitude = try row.optional(Double.self)
        let onGround = try row.optional(Bool.self)
        let velocity = try row.optional(Double.self)
        let track = try row.optional(Double.self)
        let verticalRate = try row.optional(Double.self)
        _ = try row.optional([Int].self) // Sensor IDs are outside the app's scope.
        let geometricAltitude = try row.optional(Double.self)
        aircraft = Aircraft(
            icao24: identifier, callsign: callsign, originCountry: country?.isEmpty == false ? country : nil,
            timePosition: timePosition, lastContact: lastContact, longitude: longitude, latitude: latitude,
            barometricAltitude: barometricAltitude, onGround: onGround, velocity: velocity,
            trueTrack: track, verticalRate: verticalRate, geometricAltitude: geometricAltitude
        )
    }
}

private extension UnkeyedDecodingContainer {
    mutating func optional<T: Decodable>(_ type: T.Type) throws -> T? {
        guard !isAtEnd else { return nil }
        return try decodeIfPresent(type)
    }
}

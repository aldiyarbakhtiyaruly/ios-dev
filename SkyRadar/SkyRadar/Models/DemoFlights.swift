import Foundation

// Fictional flights for offline demonstrations only. Times are minutes relative to the sample.
struct DemoFlights {
    struct Entry {
        let from: String
        let to: String
        let departure: Int
        let arrival: Int
        let model: String

        init(_ from: String, _ to: String, _ departure: Int, _ arrival: Int, _ model: String) {
            self.from = from
            self.to = to
            self.departure = departure
            self.arrival = arrival
            self.model = model
        }
    }

    private static let entries: [String: Entry] = [
        "SKY851": Entry("ALA", "NQZ", -42, 48, "Airbus A320"),
        "SKY214": Entry("GVA", "ACH", -32, 14, "Airbus A220"),
        "ALP803": Entry("BSL", "LUG", -21, 26, "Embraer E190"),
        "NVA116": Entry("ZRH", "GVA", 25, 76, "Airbus A220"),
        "LUX775": Entry("ZRH", "GVA", -35, 10, "Airbus A320"),
        "HEL632": Entry("BRN", "ZRH", -12, 17, "Embraer E190"),
        "ITA502": Entry("LUG", "BSL", -19, 23, "Airbus A319"),
        "BRN441": Entry("BRN", "GVA", 8, 47, "ATR 72"),
        "BAS021": Entry("GVA", "BSL", -30, 9, "Airbus A320"),
        "GVA702": Entry("GVA", "ZRH", -3, 44, "Airbus A220"),
        "VTR409": Entry("SFO", "LAX", -7, 64, "Boeing 737"),
        "STP221": Entry("LHR", "CDG", -5, 60, "Airbus A320"),
        "D0000C": Entry("ZRH", "BRN", -8, 32, "Embraer E190"),
        "PAC822": Entry("HND", "KIX", -5, 69, "Boeing 787")
    ]

    private static func airport(_ code: String, _ icao: String, _ city: String,
                                _ lat: Double, _ lon: Double) -> RouteAirport {
        RouteAirport(iataCode: code, icaoCode: icao, municipality: city, name: nil, latitude: lat, longitude: lon)
    }

    private static let airports = [
        airport("ALA", "UAAA", "Almaty", 43.356, 77.044),
        airport("NQZ", "UACC", "Astana", 51.022, 71.467),
        airport("GVA", "LSGG", "Geneva", 46.238, 6.109),
        airport("ACH", "LSZR", "Altenrhein", 47.485, 9.561),
        airport("BSL", "LFSB", "Basel", 47.59, 7.53),
        airport("LUG", "LSZA", "Lugano", 46.0, 8.91),
        airport("BRN", "LSZB", "Bern", 46.91, 7.50),
        airport("ZRH", "LSZH", "Zurich", 47.46, 8.55),
        airport("SFO", "KSFO", "San Francisco", 37.62, -122.38),
        airport("LAX", "KLAX", "Los Angeles", 33.94, -118.41),
        airport("LHR", "EGLL", "London", 51.47, -0.46),
        airport("CDG", "LFPG", "Paris", 49.01, 2.55),
        airport("HND", "RJTT", "Tokyo", 35.55, 139.78),
        airport("KIX", "RJBB", "Osaka", 34.43, 135.24)
    ]

    static func find(_ code: String) -> Entry? { entries[code.uppercased()] }

    static func route(_ code: String) -> FlightRoute? {
        guard let row = find(code), let from = airports.first(where: { $0.code == row.from }),
              let to = airports.first(where: { $0.code == row.to }) else { return nil }
        return FlightRoute(callsign: code, callsignIcao: nil, callsignIata: nil, airline: nil,
                           origin: from, midpoint: nil, destination: to)
    }
}

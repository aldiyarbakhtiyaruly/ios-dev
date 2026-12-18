import CoreLocation

struct RouteAirport: Decodable, Equatable {
    let iataCode: String?
    let icaoCode: String
    let municipality: String?
    let name: String?
    let latitude: Double
    let longitude: Double

    var code: String {
        if icaoCode == "UACC" { return "NQZ" }
        guard let iataCode, iataCode.count == 3 else { return icaoCode }
        return iataCode
    }

    var city: String {
        if icaoCode == "UACC" { return "Astana" }
        if let municipality, !municipality.isEmpty { return municipality }
        if let name, !name.isEmpty { return name }
        return icaoCode
    }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

struct FlightRoute: Decodable, Equatable {
    struct Airline: Decodable, Equatable { let name: String }
    let callsign: String
    let callsignIcao: String?
    let callsignIata: String?
    let airline: Airline?
    let origin: RouteAirport
    let midpoint: RouteAirport?
    let destination: RouteAirport

    var airports: [RouteAirport] { [origin, midpoint, destination].compactMap { $0 } }

    var flightName: String {
        [airline?.name, callsignIata, midpoint.map { "via \($0.code)" }]
            .compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
    }

    // A callsign can be reused on a different route. Check each leg against the reported position.
    func fits(_ point: CLLocationCoordinate2D?) -> Bool {
        let stops = airports.map { CLLocation(latitude: $0.latitude, longitude: $0.longitude) }
        return zip(stops, stops.dropFirst()).contains { start, end in
            let direct = start.distance(from: end)
            guard direct > 1000 else { return false }
            guard let point else { return true }
            let here = CLLocation(latitude: point.latitude, longitude: point.longitude)
            return here.distance(from: start) + here.distance(from: end) < direct * 1.4 + 30_000
        }
    }

    func distanceText(from point: CLLocationCoordinate2D?) -> String? {
        guard let point else { return nil }
        let meters = CLLocation(latitude: point.latitude, longitude: point.longitude)
            .distance(from: CLLocation(latitude: destination.latitude, longitude: destination.longitude))
        return "\(Int((meters / 1000).rounded())) km to \(destination.code) (direct)"
    }

    static func demo(_ callsign: String) -> FlightRoute? { DemoFlights.route(callsign) }
}

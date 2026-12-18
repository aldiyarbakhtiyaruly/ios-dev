import Foundation
import CoreLocation

struct FlightRouteService {
    private struct Envelope: Decodable {
        struct Result: Decodable { let flightroute: FlightRoute? }
        let response: Result
    }

    static func normalized(_ raw: String?) -> String? {
        guard let code = raw?.trimmingCharacters(in: .whitespacesAndNewlines).uppercased(),
              (3...8).contains(code.count),
              code.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber) }) else { return nil }
        return code
    }

    static func decode(_ data: Data, callsign: String) -> FlightRoute? {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        guard let route = try? decoder.decode(Envelope.self, from: data).response.flightroute,
              [route.callsign, route.callsignIcao, route.callsignIata].contains(callsign),
              route.airports.allSatisfy({ !$0.code.isEmpty && CLLocationCoordinate2DIsValid($0.coordinate) })
        else { return nil }
        return route
    }

    private func primary(_ callsign: String) async throws -> FlightRoute? {
        guard let code = Self.normalized(callsign),
              let url = URL(string: "https://api.adsbdb.com/v0/callsign/" + code) else { return nil }
        let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 9)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        if http.statusCode == 404 { return nil }
        guard http.statusCode == 200 else { throw URLError(.badServerResponse) }
        return Self.decode(data, callsign: code)
    }

    private struct HexRoute: Decodable {
        struct Airport: Decodable {
            let iata: String?
            let icao: String
            let name: String?
            let latitude: Double
            let longitude: Double

            var value: RouteAirport {
                RouteAirport(iataCode: iata, icaoCode: icao, municipality: nil, name: name,
                             latitude: latitude, longitude: longitude)
            }
        }
        let callsign: String
        let origin: Airport
        let destination: Airport
        let airports: [Airport]?
    }

    static func decodeBackup(_ data: Data, callsign: String) -> FlightRoute? {
        guard let result = try? JSONDecoder().decode(HexRoute.self, from: data),
              result.callsign.uppercased() == callsign, (result.airports?.count ?? 2) <= 3 else { return nil }
        let route = FlightRoute(callsign: callsign, callsignIcao: nil, callsignIata: nil, airline: nil,
            origin: result.origin.value,
            midpoint: result.airports?.count == 3 ? result.airports?[1].value : nil,
            destination: result.destination.value)
        guard route.airports.allSatisfy({ !$0.code.isEmpty && CLLocationCoordinate2DIsValid($0.coordinate) })
        else { return nil }
        return route
    }

    func fetch(_ callsign: String, backup: Bool) async throws -> FlightRoute? {
        guard let code = Self.normalized(callsign) else { return nil }
        if !backup { return try await primary(code) }
        try Task.checkCancellation()
        guard let url = URL(string: "https://hexdb.io/api/v2/routes/" + code) else { return nil }
        let (data, response) = try await URLSession.shared.data(for: URLRequest(url: url, timeoutInterval: 7))
        guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        if http.statusCode == 404 { return nil }
        guard http.statusCode == 200 else { throw URLError(.badServerResponse) }
        return Self.decodeBackup(data, callsign: code)
    }
}

// Share airport data between visible rows, radar and details. Times are recomputed for each report.
actor RouteDirectory {
    static let shared = RouteDirectory()
    private var recent: [String: (expiry: Date, route: FlightRoute?)] = [:]
    private var pending: [String: Task<FlightRoute?, Error>] = [:]

    func find(_ code: String, position: CLLocationCoordinate2D?) async throws -> FlightRoute? {
        if let route = try? await cached(code, backup: false), route.fits(position) { return route }
        guard let backup = try await cached(code, backup: true), backup.fits(position) else { return nil }
        return backup
    }

    private func cached(_ callsign: String, backup: Bool) async throws -> FlightRoute? {
        let code = backup ? "backup/" + callsign : callsign
        while true {
            try Task.checkCancellation()
            if let hit = recent[code], hit.expiry > Date() { return hit.route }
            if let pending = pending[code] { return try await pending.value }
            if pending.count < 4 { break }
            try await Task.sleep(nanoseconds: 150_000_000)
        }
        let job = Task { try await FlightRouteService().fetch(callsign, backup: backup) }
        pending[code] = job
        defer { pending[code] = nil }
        let result = try await job.value
        if recent.count >= 256 {
            recent = recent.filter { $0.value.expiry > Date() }
            if recent.count >= 256, let oldest = recent.min(by: { $0.value.expiry < $1.value.expiry }) {
                recent[oldest.key] = nil
            }
        }
        recent[code] = (Date().addingTimeInterval(result == nil ? 180 : 900), result)
        return result
    }
}

// One active lookup per screen. A late response cannot overwrite a different selection.
@MainActor
final class FlightRouteLookup {
    // Allow searches for the passenger number already shown on a card.
    private static let numbers: NSCache<NSString, NSString> = {
        let cache = NSCache<NSString, NSString>()
        cache.countLimit = 256
        return cache
    }()

    static func matches(_ plane: Aircraft, query: String) -> Bool {
        if plane.matches(query) { return true }
        guard let callsign = plane.callsign,
              let number = numbers.object(forKey: callsign.uppercased() as NSString) else { return false }
        return (number as String).localizedCaseInsensitiveContains(query.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    private var task: Task<Void, Never>?
    private var key: String?
    private var retryAfter: Date?
    private(set) var route: FlightRoute? {
        didSet {
            if let route, let number = route.callsignIata {
                Self.numbers.setObject(number as NSString, forKey: (route.callsignIcao ?? route.callsign).uppercased() as NSString)
            }
        }
    }
    private(set) var message = "Route unavailable"

    deinit { task?.cancel() }

    func cancel() {
        task?.cancel()
        task = nil
        key = nil
        route = nil
    }

    func select(_ plane: Aircraft?, source: DataSource?, inList: Bool = false,
                update: @escaping () -> Void) {
        let callsign = FlightRouteService.normalized(plane?.callsign)
        let newKey = [plane?.icao24, callsign, source?.rawValue].compactMap { $0 }.joined(separator: "/")
        guard key != newKey || (retryAfter ?? .distantFuture) <= Date() else { update(); return }
        task?.cancel()
        key = newKey
        retryAfter = nil
        route = nil
        message = "Route unavailable"
        if source == .demo, let plane {
            route = FlightRoute.demo(callsign ?? plane.icao24)
            update()
            return
        }
        guard let callsign, source == .live else {
            if source == .cached { message = "Route unavailable offline" }
            else if callsign == nil { message = "Flight number unavailable" }
            update()
            return
        }
        if let timestamp = plane?.timePosition ?? plane?.lastContact,
           let (published, _) = FlightSchedule.lookup(callsign, at: Date(timeIntervalSince1970: timestamp)),
           published.fits(plane?.coordinate) {
            route = published
            update()
            return
        }
        message = "Finding flight…"
        update()
        task = Task { [weak self] in
            do {
                if inList { try await Task.sleep(nanoseconds: 350_000_000) }
                let result = try await RouteDirectory.shared.find(callsign, position: plane?.coordinate)
                guard !Task.isCancelled, let self else { return }
                self.route = result
                self.retryAfter = Date().addingTimeInterval(result == nil ? 180 : 900)
                self.message = "Route unavailable"
            } catch {
                guard !Task.isCancelled, let self else { return }
                self.message = "Could not load flight times"
                self.retryAfter = Date().addingTimeInterval(30)
            }
            update()
        }
    }
}

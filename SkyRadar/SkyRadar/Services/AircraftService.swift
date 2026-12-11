import Foundation

struct AircraftLoad {
    let snapshot: AircraftSnapshot
    let remainingCredits: Int?
}

protocol AircraftServiceProtocol {
    func fetch(region: AircraftRegion, completion: @escaping (Result<AircraftLoad, APIError>) -> Void)
}

final class AircraftService: AircraftServiceProtocol {
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func fetch(region: AircraftRegion, completion: @escaping (Result<AircraftLoad, APIError>) -> Void) {
        var endpoint = URLComponents()
        endpoint.scheme = "https"
        endpoint.host = "opensky-network.org"
        endpoint.path = "/api/states/all"
        endpoint.queryItems = region.queryItems.isEmpty ? nil : region.queryItems
        guard let url = endpoint.url else {
            completion(.failure(.invalidResponse))
            return
        }
        let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        session.dataTask(with: request) { data, response, error in
            let result = Self.parse(data: data, response: response, error: error, region: region)
            DispatchQueue.main.async { completion(result) }
        }.resume()
    }

    static func parse(data: Data?, response: URLResponse?, error: Error?, region: AircraftRegion,
                      now: Date = Date()) -> Result<AircraftLoad, APIError> {
        if let error {
            return .failure((error as? URLError)?.code == .timedOut ? .timeout : .connection)
        }
        guard let response = response as? HTTPURLResponse else { return .failure(.invalidResponse) }
        let credits = response.value(forHTTPHeaderField: "X-Rate-Limit-Remaining").flatMap(Int.init)
        switch response.statusCode {
        case 200...299: break
        case 401, 403: return .failure(.unauthorized)
        case 429:
            let seconds = response.value(forHTTPHeaderField: "X-Rate-Limit-Retry-After-Seconds")
            let retry = response.value(forHTTPHeaderField: "Retry-After")
            return .failure(.rateLimited(retryAt: retryDate(seconds ?? retry, now: now), remaining: credits))
        default: return .failure(.server(response.statusCode))
        }
        guard let data, !data.isEmpty else { return .failure(.emptyResponse) }
        guard let decoded = try? JSONDecoder().decode(AircraftResponse.self, from: data) else {
            return .failure(.invalidJSON)
        }
        let snapshot = AircraftSnapshot(aircraft: decoded.aircraft, region: region,
            reportTime: Date(timeIntervalSince1970: decoded.time), fetchedAt: now, source: .live)
        return .success(AircraftLoad(snapshot: snapshot, remainingCredits: credits))
    }

    private static func retryDate(_ value: String?, now: Date) -> Date? {
        guard let value else { return nil }
        if let seconds = Double(value), seconds.isFinite, seconds >= 0 {
            return now.addingTimeInterval(seconds)
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "EEE, dd MMM yyyy HH:mm:ss z"
        return formatter.date(from: value)
    }
}

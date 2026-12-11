import Foundation

final class MockAircraftService: AircraftServiceProtocol {
    private let bundle: Bundle

    init(bundle: Bundle = .main) {
        self.bundle = bundle
    }

    func fetch(region: AircraftRegion, completion: @escaping (Result<AircraftLoad, APIError>) -> Void) {
        guard let url = bundle.url(forResource: "sample_aircraft", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let response = try? JSONDecoder().decode(AircraftResponse.self, from: data) else {
            completion(.failure(.demoUnavailable))
            return
        }
        let aircraft = response.aircraft.filter { plane in
            guard let point = plane.coordinate else {
                return region == .switzerland || region == .europe || region == .worldwide
            }
            return region.contains(point)
        }
        let snapshot = AircraftSnapshot(aircraft: aircraft, region: region,
            reportTime: Date(timeIntervalSince1970: response.time), fetchedAt: Date(), source: .demo)
        completion(.success(AircraftLoad(snapshot: snapshot, remainingCredits: nil)))
    }
}

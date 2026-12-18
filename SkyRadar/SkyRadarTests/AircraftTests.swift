import XCTest
@testable import SkyRadar

final class AircraftTests: XCTestCase {
    private let sample = """
    {"time":1700000000,"states":[
      ["d00001"," SKY214 ","Switzerland",1699999999,1700000000,8.54,47.37,9753.6,false,230.5,84,2,null,9810],
      ["d00002","ALP803","France",1699999999,1699999999,7.46,46.94,430,true,0,110,0,null,470],
      ["d00003",null,null,null,null,null,null,null,null,null,null,null,null,null]
    ]}
    """

    private var appBundle: Bundle {
        #if SWIFT_PACKAGE
        Bundle.module
        #else
        Bundle.main
        #endif
    }

    private func aircraft() throws -> [Aircraft] {
        try JSONDecoder().decode(AircraftResponse.self, from: Data(sample.utf8)).aircraft
    }

    func testDecodesStateVectorAndTrimsCallsign() throws {
        let planes = try aircraft()
        XCTAssertEqual(planes.count, 3)
        let first = try XCTUnwrap(planes.first)
        XCTAssertEqual(first.name, "SKY214")
        XCTAssertEqual(first.icao24, "d00001")
        XCTAssertEqual(first.coordinate?.latitude, 47.37)
        XCTAssertEqual(first.lastContact, 1_700_000_000)
        XCTAssertEqual(first.geometricAltitude, 9810)
    }

    func testMissingValuesAndShortRows() throws {
        let plane = try XCTUnwrap(try aircraft().last)
        XCTAssertEqual(plane.name, "Unknown flight")
        XCTAssertEqual(plane.country, "Unknown country")
        XCTAssertNil(plane.coordinate)
        XCTAssertNil(plane.velocity)
        XCTAssertNil(plane.barometricAltitude)
        XCTAssertNil(plane.contactDate)
        XCTAssertEqual(plane.status, .unknown)
        let short = Data(#"{"time":1,"states":[["d00001"]]}"#.utf8)
        XCTAssertNil(try JSONDecoder().decode(AircraftResponse.self, from: short).aircraft.first?.trueTrack)
    }

    func testNullEmptyAndOmittedStates() throws {
        for body in [#"{"time":1,"states":null}"#, #"{"time":1,"states":[]}"#, #"{"time":1}"#] {
            XCTAssertTrue(try JSONDecoder().decode(AircraftResponse.self, from: Data(body.utf8)).aircraft.isEmpty)
        }
    }

    func testSpeedAndAltitudeConversions() throws {
        let plane = try XCTUnwrap(try aircraft().first)
        XCTAssertEqual(try XCTUnwrap(plane.knots), 448.056, accuracy: 0.01)
        XCTAssertEqual(try XCTUnwrap(plane.kilometersPerHour), 829.8, accuracy: 0.01)
        XCTAssertEqual(try XCTUnwrap(plane.feet), 32_000, accuracy: 0.01)
        XCTAssertEqual(AppSettings().speed(nil), "N/A")
    }

    func testStatusAndMaximumFilters() throws {
        let planes = try aircraft()
        let ground = AircraftFilter(status: .ground)
        XCTAssertEqual(ground.apply(to: planes).map(\.icao24), ["d00002"])
        let ceiling = AircraftFilter(maximumAltitude: 1000, maximumSpeed: 100)
        XCTAssertEqual(ceiling.apply(to: planes).map(\.icao24), ["d00002"])
    }

    func testSortingAndCaseInsensitiveSearch() throws {
        let planes = try aircraft()
        let byName = AircraftFilter(sort: .name)
        XCTAssertEqual(byName.apply(to: planes).map(\.icao24), ["d00002", "d00001", "d00003"])
        let bySpeed = AircraftFilter(sort: .speed)
        XCTAssertEqual(bySpeed.apply(to: planes).map(\.icao24), ["d00001", "d00002", "d00003"])
        XCTAssertEqual(planes.filter { $0.matches(" swiss ") }.count, 0)
        XCTAssertEqual(planes.filter { $0.matches(" SWITZERLAND ") }.map(\.icao24), ["d00001"])
        XCTAssertEqual(planes.filter { $0.matches("D00002") }.map(\.icao24), ["d00002"])
    }

    func testStatisticsExcludeMissingMeasurements() throws {
        let statistics = AircraftStatistics(try aircraft())
        XCTAssertEqual(statistics.total, 3)
        XCTAssertEqual(statistics.airborneFraction, 0.5)
        XCTAssertEqual(statistics.averageSpeed, 115.25)
        XCTAssertEqual(statistics.averageAltitude, 5091.8)
        XCTAssertEqual(statistics.activity[.climbing], 1)
        XCTAssertEqual(statistics.activity[.unknown], 1)
        XCTAssertEqual(statistics.altitudeBands, [1, 0, 0, 0, 1])
    }

    func testBookmarksPreventDuplicatesAndPersistOrder() throws {
        let name = "SkyRadarTests.\(UUID())"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let store = SavedAircraftStore(defaults: defaults)
        let planes = try aircraft()
        store.save(planes[1], source: .live)
        store.save(planes[0], source: .live)
        store.save(planes[1], source: .live)
        XCTAssertEqual(SavedAircraftStore(defaults: defaults).all.map(\.aircraft.icao24), ["d00002", "d00001"])
        store.remove("d00002")
        XCTAssertEqual(SavedAircraftStore(defaults: defaults).all.map(\.aircraft.icao24), ["d00001"])
    }

    func testCacheRestoresSnapshotAndTimestampByRegion() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let cache = AircraftCache(directory: directory)
        let time = Date(timeIntervalSince1970: 1234)
        let snapshot = AircraftSnapshot(aircraft: try aircraft(), region: .switzerland,
            reportTime: time, fetchedAt: time, source: .live)
        try cache.save(snapshot)
        XCTAssertNil(cache.load(region: .asia))
        let cached = try XCTUnwrap(cache.load(region: .switzerland))
        XCTAssertEqual(cached.fetchedAt, time)
        XCTAssertEqual(cached.source, .cached)
        XCTAssertEqual(cached.aircraft, snapshot.aircraft)
    }

    func testMockServiceUsesBundledDataAndRegionalBounds() throws {
        let service = MockAircraftService(bundle: appBundle)
        var loads: [AircraftLoad] = []
        service.fetch(region: .switzerland) { result in
            if case .success(let load) = result { loads.append(load) }
        }
        service.fetch(region: .kazakhstan) { result in
            if case .success(let load) = result { loads.append(load) }
        }
        XCTAssertEqual(loads.count, 2)
        let swiss = try XCTUnwrap(loads.first)
        XCTAssertEqual(swiss.snapshot.source, .demo)
        XCTAssertNil(swiss.remainingCredits)
        XCTAssertTrue(swiss.snapshot.aircraft.contains { $0.name == "SKY214" })
        XCTAssertEqual(loads.last?.snapshot.aircraft.map(\.name), ["SKY851"])
    }

    func testEveryDemoAircraftHasTwoSimulatedTimes() throws {
        var flights: [Aircraft] = []
        MockAircraftService(bundle: appBundle).fetch(region: .worldwide) { result in
            if case .success(let load) = result { flights = load.snapshot.aircraft }
        }
        XCTAssertEqual(flights.count, 14)
        for aircraft in flights {
            let route = try XCTUnwrap(FlightRoute.demo(aircraft.callsign ?? aircraft.icao24))
            let timing = FlightTiming(plane: aircraft, route: route, source: .demo)
            XCTAssertLessThan(try XCTUnwrap(timing.departure), try XCTUnwrap(timing.arrival))
            XCTAssertNotEqual(timing.departureText, "—")
            XCTAssertNotEqual(timing.arrivalText, "—")
            XCTAssertTrue(timing.caption.contains("Demo"))
        }
    }

    func testHTTPRateLimitMetadataAndErrors() throws {
        let url = try XCTUnwrap(URL(string: "https://opensky-network.org/api/states/all"))
        let rateLimit = HTTPURLResponse(url: url, statusCode: 429, httpVersion: nil,
            headerFields: ["X-Rate-Limit-Retry-After-Seconds": "120", "X-Rate-Limit-Remaining": "0"])
        let denied = HTTPURLResponse(url: url, statusCode: 403, httpVersion: nil, headerFields: nil)
        let success = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)
        let time = Date(timeIntervalSince1970: 1000)
        XCTAssertEqual(failure(AircraftService.parse(data: nil, response: rateLimit, error: nil, region: .switzerland, now: time)),
            .rateLimited(retryAt: time + 120, remaining: 0))
        XCTAssertEqual(failure(AircraftService.parse(data: nil, response: denied, error: nil, region: .switzerland)), .unauthorized)
        XCTAssertEqual(failure(AircraftService.parse(data: nil, response: success, error: nil, region: .switzerland)), .emptyResponse)
        XCTAssertEqual(failure(AircraftService.parse(data: Data("oops".utf8), response: success, error: nil,
            region: .switzerland)), .invalidJSON)
        XCTAssertEqual(failure(AircraftService.parse(data: nil, response: nil, error: URLError(.timedOut), region: .switzerland)), .timeout)
    }

    private func failure(_ result: Result<AircraftLoad, APIError>) -> APIError? {
        if case .failure(let error) = result { return error }
        XCTFail("Expected an API failure")
        return nil
    }
}

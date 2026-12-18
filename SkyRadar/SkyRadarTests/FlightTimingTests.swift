import XCTest
@testable import SkyRadar

final class FlightTimingTests: XCTestCase {
    private let date = Date(timeIntervalSince1970: 1_797_600_301)

    private func sample(speed: Double?, ground: Bool = false) -> Aircraft {
        Aircraft(icao24: "4caecd", callsign: "AYN7352", originCountry: "Ireland",
            timePosition: date.timeIntervalSince1970, lastContact: date.timeIntervalSince1970,
            longitude: 79.1641, latitude: 50.521, barometricAltitude: 6866, onGround: ground,
            velocity: speed, trueTrack: 285, verticalRate: 9.75, geometricAltitude: 6774)
    }

    func testPublishedTimesUseAirportZoneAndExpire() throws {
        let route = try XCTUnwrap(FlightSchedule.lookup("AYN7352", at: date)?.0)
        let timing = FlightTiming(plane: sample(speed: 193), route: route, source: .live, now: date)
        XCTAssertTrue(timing.scheduled)
        XCTAssertEqual(timing.time(timing.departure), "18:10")
        XCTAssertEqual(timing.time(timing.arrival), "19:35")
        XCTAssertEqual(route.origin.code, "PLX")
        XCTAssertNil(FlightSchedule.lookup("AYN7352", at: date.addingTimeInterval(200 * 86400)))
        XCTAssertNil(FlightSchedule.lookup("OTHER", at: date))
    }

    func testEstimatesRequireCurrentPositionAndAirborneSpeed() throws {
        let scheduled = try XCTUnwrap(FlightSchedule.lookup("AYN7352", at: date)?.0)
        let route = FlightRoute(callsign: "TEST", callsignIcao: nil, callsignIata: nil, airline: nil,
            origin: scheduled.origin, midpoint: nil, destination: scheduled.destination)
        let airborne = sample(speed: 193)
        let timing = FlightTiming(plane: airborne, route: route, source: .live, now: date)
        XCTAssertFalse(timing.scheduled)
        XCTAssertLessThan(try XCTUnwrap(timing.departure), date)
        XCTAssertGreaterThan(try XCTUnwrap(timing.arrival), date)
        XCTAssertTrue((0...1).contains(try XCTUnwrap(timing.fraction)))
        for plane in [sample(speed: nil), sample(speed: 0), sample(speed: 100, ground: true)] {
            XCTAssertNil(FlightTiming(plane: plane, route: route, source: .live, now: date).arrival)
        }
        XCTAssertNil(FlightTiming(plane: airborne, route: route, source: .live, now: date + 180).arrival)
        XCTAssertNil(FlightTiming(plane: airborne, route: route, source: .cached, now: date).arrival)
    }

    @MainActor
    func testPublishedFlightCanBeFoundByPassengerNumber() {
        let plane = sample(speed: 193)
        let lookup = FlightRouteLookup()
        lookup.select(plane, source: .live) {}
        XCTAssertEqual(lookup.route?.callsignIata, "FS7352")
        XCTAssertTrue(FlightRouteLookup.matches(plane, query: "fs7352"))
        XCTAssertFalse(FlightRouteLookup.matches(plane, query: "FS9999"))
    }

    func testModelFallsBackToTypeCode() {
        let aircraft = AircraftModelService.Record(hex: "4CAECD", manufacturer: "Airbus",
            type: nil, icaoTypeCode: "A320", registration: nil)
        XCTAssertEqual(aircraft.model, "Airbus A320")
    }
}

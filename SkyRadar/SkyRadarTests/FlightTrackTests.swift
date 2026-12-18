import XCTest
import MapKit
@testable import SkyRadar

final class FlightTrackTests: XCTestCase {
    private func plane(_ time: Int, longitude: Double = 8, ground: Bool = false,
                       speed: Double? = 220, heading: Double? = 90) -> Aircraft {
        Aircraft(icao24: "4b1801", callsign: "TEST", originCountry: "Switzerland",
                 timePosition: Double(time), lastContact: Double(time), longitude: longitude,
                 latitude: 47, barometricAltitude: 9000, onGround: ground, velocity: speed,
                 trueTrack: heading, verticalRate: 0, geometricAltitude: 9050)
    }

    func testForecastIsBoundedAndDoesNotAlterReportedPosition() throws {
        let aircraft = plane(100)
        let forecast = try XCTUnwrap(aircraft.estimatedPosition(at: Date(timeIntervalSince1970: 110)))
        let distance = CLLocation(latitude: 47, longitude: 8)
            .distance(from: CLLocation(latitude: forecast.latitude, longitude: forecast.longitude))
        XCTAssertEqual(distance, 2200, accuracy: 10)
        XCTAssertGreaterThan(forecast.longitude, 8)
        XCTAssertEqual(aircraft.longitude, 8)
        XCTAssertEqual(aircraft.estimatedPosition(at: Date(timeIntervalSince1970: 1000))?.longitude,
                       aircraft.projectedPosition(seconds: 120)?.longitude)
        XCTAssertLessThan(try XCTUnwrap(plane(100, longitude: 179.99).projectedPosition(seconds: 10)).longitude, -179)
    }

    func testGroundAndMissingMeasurementsStayFixed() {
        for item in [plane(100, ground: true), plane(100, speed: nil), plane(100, heading: nil)] {
            XCTAssertEqual(item.projectedPosition(seconds: 20)?.longitude, item.longitude)
        }
    }

    func testTrailIgnoresOldAndDuplicateReportsAndBreaksAfterGap() {
        var track = FlightTrack()
        for index in 0..<30 {
            track.record(plane(100 + index * 10, longitude: 8 + Double(index) * 0.01))
        }
        XCTAssertEqual(track.coordinates.count, 24)
        track.record(plane(300))
        track.record(plane(390))
        track.record(plane(400, longitude: 8.29))
        XCTAssertEqual(track.coordinates.last?.longitude, 8.29)
        XCTAssertEqual(track.coordinates.count, 24)
        track.record(plane(800, longitude: 8.30))
        XCTAssertEqual(track.coordinates.count, 1)
        track.record(plane(810, longitude: 100))
        XCTAssertEqual(track.coordinates.count, 1)
    }

    @MainActor
    func testRadarReusesPinAndSeparatesObservedAndEstimatedSegments() throws {
        let map = MKMapView(frame: CGRect(x: 0, y: 0, width: 320, height: 400))
        let radar = RadarTraffic(map: map)
        var history = FlightTrack()
        let first = plane(100)
        let next = plane(110, longitude: 8.025)
        history.record(first)
        radar.display([first], at: Date(timeIntervalSince1970: 100))
        let pin = try XCTUnwrap(radar.pins[first.icao24])
        pin.advance(to: Date(timeIntervalSince1970: 110))
        let beforeRefresh = pin.coordinate.longitude
        history.record(next)
        radar.display([next], at: Date(timeIntervalSince1970: 110))
        XCTAssertTrue(radar.pins[next.icao24] === pin)
        XCTAssertEqual(pin.coordinate.longitude, beforeRefresh)
        pin.advance(to: Date(timeIntervalSince1970: 113))
        XCTAssertEqual(pin.coordinate.longitude, next.projectedPosition(seconds: 3)?.longitude)
        radar.showTrail(for: next.icao24, history: history)
        XCTAssertEqual(map.overlays.count, 2)
        radar.showTrail(for: nil, history: nil)
        XCTAssertTrue(map.overlays.isEmpty)
        radar.display([], at: Date())
        XCTAssertTrue(radar.pins.isEmpty)
    }

    func testThumbnailCreditAndMissingPhoto() throws {
        let json = """
        {"photos":[{"thumbnail":{"src":"https://t.plnspttrs.net/small.jpg"},
        "thumbnail_large":{"src":"https://t.plnspttrs.net/large.jpg"},
        "link":"https://www.planespotters.net/photo/123","photographer":"Sample Author"}]}
        """
        let photo = try XCTUnwrap(AircraftPhotoService.firstPhoto(in: Data(json.utf8)))
        XCTAssertEqual(photo.imageURL.lastPathComponent, "large.jpg")
        XCTAssertEqual(photo.photographer, "Sample Author")
        XCTAssertNil(try AircraftPhotoService.firstPhoto(in: Data(#"{"photos":[]}"#.utf8)))
        let untrusted = json.replacingOccurrences(of: "www.planespotters.net", with: "example.com")
        XCTAssertNil(try AircraftPhotoService.firstPhoto(in: Data(untrusted.utf8)))
    }
}

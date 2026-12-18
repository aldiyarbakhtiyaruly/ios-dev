import XCTest
import MapKit
@testable import SkyRadar

final class FlightRouteTests: XCTestCase {
    private let fixture = """
    {"response":{"flightroute":{
      "callsign":"TEST11","callsign_icao":"TEST11","callsign_iata":"T11",
      "airline":{"name":"Sample Air"},
      "origin":{"iata_code":"ALA","icao_code":"UAAA","municipality":"Almaty","latitude":43.35,"longitude":77.04},
      "destination":{"iata_code":"NQZ","icao_code":"UACC","municipality":"Nur-Sultan","latitude":51.02,"longitude":71.47}
    }}}
    """

    func testLookupMatchesCallsignAndDisplaysCurrentCity() throws {
        let data = Data(fixture.utf8)
        let route = try XCTUnwrap(FlightRouteService.decode(data, callsign: "TEST11"))
        XCTAssertEqual(route.flightName, "Sample Air · T11")
        XCTAssertEqual(route.origin.code, "ALA")
        XCTAssertEqual(route.destination.city, "Astana")
        XCTAssertEqual(route.destination.code, "NQZ")
        XCTAssertEqual(route.distanceText(from: route.destination.coordinate), "0 km to NQZ (direct)")
        XCTAssertNil(route.distanceText(from: nil))
        XCTAssertNil(FlightRouteService.decode(data, callsign: "OTHER"))
    }

    func testRejectsUnrelatedRouteForCurrentPosition() throws {
        let route = try XCTUnwrap(FlightRouteService.decode(Data(fixture.utf8), callsign: "TEST11"))
        XCTAssertTrue(route.fits(CLLocationCoordinate2D(latitude: 47, longitude: 74)))
        XCTAssertFalse(route.fits(CLLocationCoordinate2D(latitude: 47, longitude: 8)))
        let loop = FlightRoute(callsign: "TEST11", callsignIcao: nil, callsignIata: nil, airline: nil,
                               origin: route.origin, midpoint: nil, destination: route.origin)
        XCTAssertFalse(loop.fits(route.origin.coordinate))
    }

    func testRejectsInvalidAndMissingRoutes() {
        XCTAssertEqual(FlightRouteService.normalized("  abc123 "), "ABC123")
        XCTAssertNil(FlightRouteService.normalized("..//abc"))
        XCTAssertNil(FlightRouteService.normalized(nil))
        let invalid = fixture.replacingOccurrences(of: "43.35", with: "133.35")
        XCTAssertNil(FlightRouteService.decode(Data(invalid.utf8), callsign: "TEST11"))
        XCTAssertNil(FlightRouteService.decode(Data(#"{"response":"unknown callsign"}"#.utf8), callsign: "TEST11"))
        XCTAssertNil(FlightRoute.demo("OTHER"))
    }

    func testSecondProviderValidatesRouteAndAirportCoordinates() throws {
        let json = """
        {"callsign":"TEST11",
         "origin":{"icao":"EIDW","iata":"DUB","name":"Dublin Airport","latitude":53.42,"longitude":-6.27},
         "destination":{"icao":"EGLL","iata":"LHR","name":"Heathrow","latitude":51.47,"longitude":-0.46}}
        """
        let route = try XCTUnwrap(FlightRouteService.decodeBackup(Data(json.utf8), callsign: "TEST11"))
        XCTAssertEqual(route.origin.code, "DUB")
        XCTAssertEqual(route.destination.code, "LHR")
        XCTAssertNil(FlightRouteService.decodeBackup(Data(json.utf8), callsign: "OTHER"))
        let invalid = json.replacingOccurrences(of: "53.42", with: "135")
        XCTAssertNil(FlightRouteService.decodeBackup(Data(invalid.utf8), callsign: "TEST11"))
    }

    @MainActor
    func testNoDemoTimesLeakIntoAnotherSelection() throws {
        let lookup = FlightRouteLookup()
        let json = #"{"time":100,"states":[["d00002","ALP803"],["abbdef",null]]}"#
        let flights = try JSONDecoder().decode(AircraftResponse.self, from: Data(json.utf8)).aircraft
        lookup.select(flights[0], source: .demo) {}
        XCTAssertEqual(lookup.route?.origin.code, "BSL")
        lookup.select(flights[1], source: .live) {}
        XCTAssertNil(lookup.route)
        lookup.select(flights[0], source: .cached) {}
        XCTAssertNil(lookup.route)
    }

    @MainActor
    func testRouteOverlayIsSeparateFromTrackAndClearsOnSelectionChange() throws {
        let map = MKMapView(frame: CGRect(x: 0, y: 0, width: 370, height: 300))
        let routeMap = FlightRouteMap(map: map)
        let route = try XCTUnwrap(FlightRoute.demo("SKY851"))
        routeMap.show(route)
        routeMap.show(route)
        XCTAssertEqual(map.annotations.compactMap { $0 as? AirportPin }.count, 2)
        let line = try XCTUnwrap(map.overlays.first as? MKGeodesicPolyline)
        let renderer = try XCTUnwrap(RadarTraffic(map: map).renderer(for: line) as? MKPolylineRenderer)
        XCTAssertEqual(renderer.strokeColor, UIColor.systemYellow)
        routeMap.show(nil)
        XCTAssertTrue(map.overlays.isEmpty)
        XCTAssertTrue(map.annotations.isEmpty)
    }
}

import MapKit

final class AirportPin: NSObject, MKAnnotation {
    let airport: RouteAirport
    let role: String
    var coordinate: CLLocationCoordinate2D { airport.coordinate }

    init(_ airport: RouteAirport, role: String) {
        self.airport = airport
        self.role = role
    }

    func marker() -> MKAnnotationView {
        let view = MKAnnotationView(annotation: self, reuseIdentifier: nil)
        view.displayPriority = .required
        view.isEnabled = false
        view.accessibilityLabel = "\(role) \(airport.city), \(airport.code)"
        view.image = UIGraphicsImageRenderer(size: CGSize(width: 62, height: 35)).image { _ in
            UIColor.systemYellow.setFill()
            UIBezierPath(roundedRect: CGRect(x: 0, y: 0, width: 62, height: 24), cornerRadius: 8).fill()
            UIBezierPath(ovalIn: CGRect(x: 27, y: 27, width: 8, height: 8)).fill()
            let text = "\(role) \(airport.code)" as NSString
            let style: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 11, weight: .bold), .foregroundColor: RadarStyle.background
            ]
            text.draw(at: CGPoint(x: (62 - text.size(withAttributes: style).width) / 2, y: 5), withAttributes: style)
        }
        view.centerOffset = CGPoint(x: 0, y: -13.5)
        return view
    }
}

final class FlightRouteMap {
    private let map: MKMapView
    private var route: FlightRoute?
    private var line: MKGeodesicPolyline?
    private var markers: [AirportPin] = []

    init(map: MKMapView) { self.map = map }

    func show(_ newRoute: FlightRoute?) {
        guard newRoute != route else { return }
        if let line { map.removeOverlay(line) }
        map.removeAnnotations(markers)
        line = nil
        markers = []
        route = newRoute
        guard let route else { return }
        let points = route.airports.map(\.coordinate)
        let path = MKGeodesicPolyline(coordinates: points, count: points.count)
        line = path
        map.insertOverlay(path, at: 0, level: .aboveRoads)
        markers = [AirportPin(route.origin, role: "From"), AirportPin(route.destination, role: "To")]
        if let midpoint = route.midpoint { markers.append(AirportPin(midpoint, role: "Via")) }
        map.addAnnotations(markers)
    }

    func fit(including aircraft: CLLocationCoordinate2D) {
        guard let line else { return }
        let point = MKMapPoint(aircraft)
        var rect = line.boundingMapRect
        let width = MKMapRect.world.width
        // Choose the nearest world copy when the flight crosses the date line.
        let x = point.x + ((rect.midX - point.x) / width).rounded() * width
        rect = rect.union(MKMapRect(x: x - 1, y: point.y - 1, width: 2, height: 2))
        let padding = UIEdgeInsets(top: min(56, map.bounds.height * 0.32), left: 43,
                                   bottom: min(38, map.bounds.height * 0.22), right: 43)
        map.setVisibleMapRect(rect, edgePadding: padding, animated: false)
    }
}

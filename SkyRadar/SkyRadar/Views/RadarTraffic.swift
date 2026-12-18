import MapKit

// Keep pins alive across refreshes so MapKit preserves the selection and can observe motion.
final class RadarTraffic {
    private let map: MKMapView
    private(set) var pins: [String: AircraftAnnotation] = [:]
    private var observed: MKPolyline?
    private var estimate: MKPolyline?
    private var trackedID: String?
    private var lastEndpoint: CLLocationCoordinate2D?
    private var lastTrailUpdate = Date.distantPast
    private var lastWideUpdate = Date.distantPast

    init(map: MKMapView) { self.map = map }

    func display(_ aircraft: [Aircraft], at now: Date) {
        var remaining = pins
        var added: [AircraftAnnotation] = []
        for plane in aircraft {
            guard let point = plane.coordinate else { continue }
            if let pin = pins[plane.icao24] {
                remaining[plane.icao24] = nil
                if pin.aircraft != plane {
                    pin.update(plane, now: now)
                    (map.view(for: pin) as? AircraftAnnotationView)?.updateImage()
                }
            } else {
                let pin = AircraftAnnotation(aircraft: plane, coordinate: point, now: now)
                pins[plane.icao24] = pin
                added.append(pin)
            }
        }
        for key in remaining.keys { pins[key] = nil }
        if !remaining.isEmpty { map.removeAnnotations(Array(remaining.values)) }
        if !added.isEmpty { map.addAnnotations(added) }
    }

    func showTrail(for id: String?, history: FlightTrack?) {
        if let observed { map.removeOverlay(observed) }
        if let estimate { map.removeOverlay(estimate) }
        observed = nil
        estimate = nil
        lastEndpoint = nil
        trackedID = id
        if let points = history?.coordinates, points.count >= 2 {
            let line = MKPolyline(coordinates: points, count: points.count)
            observed = line
            map.addOverlay(line)
        }
        updateEstimate(at: Date())
    }

    func advance(to now: Date) {
        // At country/world scale, motion is subpixel. Avoid walking thousands of pins every frame.
        let wide = map.region.span.longitudeDelta > 12
        if !wide || now.timeIntervalSince(lastWideUpdate) >= 2 {
            lastWideUpdate = now
            for case let pin as AircraftAnnotation in map.annotations(in: map.visibleMapRect) {
                if !wide || map.view(for: pin) != nil { pin.advance(to: now) }
            }
        }
        if let trackedID { pins[trackedID]?.advance(to: now) }
        if now.timeIntervalSince(lastTrailUpdate) >= 0.5 { updateEstimate(at: now) }
    }

    private func updateEstimate(at now: Date) {
        lastTrailUpdate = now
        guard let trackedID, let pin = pins[trackedID], let start = pin.aircraft.coordinate else { return }
        let end = pin.coordinate
        if let lastEndpoint, lastEndpoint.latitude == end.latitude, lastEndpoint.longitude == end.longitude { return }
        lastEndpoint = end
        if let estimate { map.removeOverlay(estimate) }
        estimate = nil
        guard pin.aircraft.status == .airborne, abs(start.longitude - end.longitude) < 180,
              start.latitude != end.latitude || start.longitude != end.longitude else { return }
        let line = MKPolyline(coordinates: [start, end], count: 2)
        estimate = line
        map.addOverlay(line)
    }

    func renderer(for overlay: any MKOverlay) -> MKOverlayRenderer {
        guard let line = overlay as? MKPolyline else { return MKOverlayRenderer(overlay: overlay) }
        let renderer = MKPolylineRenderer(polyline: line)
        renderer.lineCap = .round
        renderer.lineJoin = .round
        renderer.lineWidth = 3
        renderer.strokeColor = RadarStyle.ice
        if line is MKGeodesicPolyline {
            renderer.strokeColor = .systemYellow
            renderer.lineWidth = 3.5
        } else if line === estimate {
            renderer.strokeColor = .systemMint
            renderer.lineDashPattern = [5, 6]
        }
        return renderer
    }
}

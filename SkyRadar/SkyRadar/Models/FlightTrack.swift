import CoreLocation

// Keep observations separate from the short prediction shown on the radar.
struct FlightTrack {
    private(set) var coordinates: [CLLocationCoordinate2D] = []
    private(set) var lastTime: TimeInterval?

    mutating func record(_ aircraft: Aircraft) {
        guard let point = aircraft.coordinate, let time = aircraft.timePosition else { return }
        if let lastTime, let previous = coordinates.last {
            guard time > lastTime else { return }
            let gap = time - lastTime
            let distance = CLLocation(latitude: previous.latitude, longitude: previous.longitude)
                .distance(from: CLLocation(latitude: point.latitude, longitude: point.longitude))
            // Don't join two separate flights, discontinuities or opposite edges of the map.
            if gap > 360 || distance > gap * 450 + 500 || abs(point.longitude - previous.longitude) > 180 {
                coordinates.removeAll()
            } else if distance < 1 {
                self.lastTime = time
                return
            }
        }
        coordinates.append(point)
        if coordinates.count > 24 { coordinates.removeFirst() }
        lastTime = time
    }
}

extension Aircraft {
    static let predictionLimit: TimeInterval = 120

    func estimatedPosition(at date: Date) -> CLLocationCoordinate2D? {
        guard let timePosition else { return coordinate }
        let elapsed = date.timeIntervalSince1970 - timePosition
        return projectedPosition(seconds: min(max(elapsed, 0), Self.predictionLimit))
    }

    func projectedPosition(seconds: Double) -> CLLocationCoordinate2D? {
        guard let start = coordinate, status == .airborne,
              let velocity, velocity > 0, velocity <= 450,
              let trueTrack, (0...360).contains(trueTrack), seconds != 0 else { return coordinate }

        let radians = Double.pi / 180
        let latitude = start.latitude * radians
        let bearing = trueTrack * radians
        let arc = velocity * seconds / 6_371_000
        let sine = sin(latitude) * cos(arc) + cos(latitude) * sin(arc) * cos(bearing)
        let endLatitude = asin(min(1, max(-1, sine)))
        let delta = atan2(sin(bearing) * sin(arc) * cos(latitude), cos(arc) - sin(latitude) * sine)
        let longitude = (start.longitude + delta / radians + 540).truncatingRemainder(dividingBy: 360) - 180
        return CLLocationCoordinate2D(latitude: endLatitude / radians, longitude: longitude)
    }
}

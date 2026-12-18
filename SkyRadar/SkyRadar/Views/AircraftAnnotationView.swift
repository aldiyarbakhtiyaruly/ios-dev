import MapKit

final class AircraftAnnotation: NSObject, MKAnnotation {
    private(set) var aircraft: Aircraft
    @objc dynamic private(set) var coordinate: CLLocationCoordinate2D
    private var correction: (start: Date, from: CLLocationCoordinate2D)?
    private var predicts: Bool
    var title: String? { aircraft.name }

    init(aircraft: Aircraft, coordinate: CLLocationCoordinate2D, now: Date) {
        self.aircraft = aircraft
        self.coordinate = coordinate
        predicts = Self.isFresh(aircraft, now: now)
        super.init()
        advance(to: now)
    }

    private static func isFresh(_ plane: Aircraft, now: Date) -> Bool {
        guard let time = plane.timePosition else { return false }
        return (-5...Aircraft.predictionLimit).contains(now.timeIntervalSince1970 - time)
    }

    func update(_ plane: Aircraft, now: Date) {
        guard plane != aircraft else { return }
        let newTime = plane.timePosition ?? 0
        let oldTime = aircraft.timePosition ?? 0
        if newTime < oldTime && newTime > 0 { return }
        if oldTime != newTime { predicts = Self.isFresh(plane, now: now) }
        aircraft = plane
        let nearby = abs(coordinate.latitude - (plane.latitude ?? 0)) < 2
            && abs(coordinate.longitude - (plane.longitude ?? 0)) < 4
        correction = nearby && newTime - oldTime <= 360 ? (now, coordinate) : nil
        advance(to: now)
    }

    func advance(to now: Date) {
        guard var target = predicts ? aircraft.estimatedPosition(at: now) : aircraft.coordinate else { return }
        if let correction {
            let fraction = max(0, now.timeIntervalSince(correction.start) / 2)
            let from = correction.from
            if fraction < 1, abs(target.longitude - from.longitude) < 180 {
                target.latitude = from.latitude + (target.latitude - from.latitude) * fraction
                target.longitude = from.longitude + (target.longitude - from.longitude) * fraction
            } else {
                self.correction = nil
            }
        }
        if coordinate.latitude != target.latitude || coordinate.longitude != target.longitude {
            coordinate = target
        }
    }
}

final class AircraftAnnotationView: MKAnnotationView {
    override var annotation: (any MKAnnotation)? {
        didSet { updateImage() }
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
        updateImage()
    }

    func updateImage() {
        guard let aircraft = (annotation as? AircraftAnnotation)?.aircraft else { return }
        let angle = CGFloat((aircraft.trueTrack ?? 0) - 90) * .pi / 180
        let tint = isSelected ? UIColor.systemYellow : (aircraft.status == .ground ? RadarStyle.muted : RadarStyle.ice)
        let symbol = UIImage(systemName: "airplane", withConfiguration: UIImage.SymbolConfiguration(pointSize: 21, weight: .bold))
        image = UIGraphicsImageRenderer(size: CGSize(width: 34, height: 34)).image { renderer in
            renderer.cgContext.translateBy(x: 17, y: 17)
            if isSelected {
                RadarStyle.background.withAlphaComponent(0.9).setFill()
                renderer.cgContext.fillEllipse(in: CGRect(x: -16, y: -16, width: 32, height: 32))
            }
            renderer.cgContext.rotate(by: angle)
            symbol?.withTintColor(tint, renderingMode: .alwaysOriginal)
                .draw(in: CGRect(x: -12, y: -12, width: 24, height: 24))
        }
        accessibilityLabel = aircraft.name
        collisionMode = .circle
        displayPriority = isSelected ? .required : .defaultHigh
    }
}

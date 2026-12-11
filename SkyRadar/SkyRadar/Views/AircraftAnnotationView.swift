import MapKit

final class AircraftAnnotation: NSObject, MKAnnotation {
    let aircraft: Aircraft
    let coordinate: CLLocationCoordinate2D

    var title: String? { aircraft.name }

    init(aircraft: Aircraft, coordinate: CLLocationCoordinate2D) {
        self.aircraft = aircraft
        self.coordinate = coordinate
    }
}

final class AircraftAnnotationView: MKAnnotationView {
    override var annotation: (any MKAnnotation)? {
        didSet { updateImage() }
    }

    func updateImage() {
        guard let aircraft = (annotation as? AircraftAnnotation)?.aircraft else { return }
        let angle = CGFloat((aircraft.trueTrack ?? 0) - 90) * .pi / 180
        let tint = aircraft.status == .ground ? RadarStyle.muted : RadarStyle.ice
        let symbol = UIImage(systemName: "airplane", withConfiguration: UIImage.SymbolConfiguration(pointSize: 21, weight: .bold))
        image = UIGraphicsImageRenderer(size: CGSize(width: 34, height: 34)).image { renderer in
            renderer.cgContext.translateBy(x: 17, y: 17)
            renderer.cgContext.rotate(by: angle)
            symbol?.withTintColor(tint, renderingMode: .alwaysOriginal)
                .draw(in: CGRect(x: -12, y: -12, width: 24, height: 24))
        }
        accessibilityLabel = aircraft.name
        collisionMode = .circle
        displayPriority = .defaultHigh
    }
}

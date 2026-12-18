import UIKit
import MapKit

// A coordinate grid for demo and cached data when map tiles may be unavailable.
final class AircraftPlotView: UIView {
    private var aircraft: [Aircraft] = []
    private var region = AircraftRegion.switzerland
    private var selected: Aircraft?
    private var zoom: CGFloat = 1
    private var offset = CGPoint.zero
    private var note = ""
    private var demoStart: Date?
    private var simulatedSeconds: Double = 0
    private var route: FlightRoute?
    var onSelect: ((Aircraft) -> Void)?

    override func awakeFromNib() {
        super.awakeFromNib()
        isOpaque = true
        addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(selectPoint)))
        addGestureRecognizer(UIPanGestureRecognizer(target: self, action: #selector(pan)))
        addGestureRecognizer(UIPinchGestureRecognizer(target: self, action: #selector(pinch)))
        accessibilityLabel = "Offline aircraft coordinate grid"
    }

    func configure(aircraft: [Aircraft], region: AircraftRegion, selected: Aircraft?, source: DataSource?,
                   demoStart: Date? = nil) {
        self.demoStart = source == .demo ? demoStart : nil
        simulatedSeconds = 0
        advanceDemo(to: Date())
        if self.region != region { zoom = 1; offset = .zero }
        self.aircraft = aircraft
        self.region = region
        self.selected = selected
        note = source.map { $0.rawValue.uppercased() + " · " } ?? ""
        note += "OFFLINE COORDINATE GRID"
        if self.demoStart != nil { note = "DEMO · SIMULATED TRACKS · 4×" }
        setNeedsDisplay()
    }

    func advanceDemo(to now: Date) {
        guard let demoStart else { return }
        let seconds = min(480, max(0, now.timeIntervalSince(demoStart)) * 4)
        guard simulatedSeconds != seconds else { return }
        simulatedSeconds = seconds
        setNeedsDisplay()
    }

    func displayedPosition(of plane: Aircraft) -> CLLocationCoordinate2D? {
        plane.projectedPosition(seconds: simulatedSeconds)
    }

    func showRoute(_ route: FlightRoute?) {
        self.route = route
        setNeedsDisplay()
    }

    func fitRoute(_ fit: Bool) {
        zoom = 1
        offset = .zero
        defer { setNeedsDisplay() }
        guard fit, let route else { return }
        let a = position(route.origin.coordinate)
        let b = position(route.destination.coordinate)
        zoom = min(14, max(0.7, min(max(1, bounds.width - 110) / max(1, abs(a.x - b.x)),
                                    max(1, bounds.height - 100) / max(1, abs(a.y - b.y)))))
        offset.x = (bounds.midX - (a.x + b.x) / 2) * zoom
        offset.y = (bounds.midY - (a.y + b.y) / 2) * zoom
    }

    func focus(on coordinate: CLLocationCoordinate2D) {
        zoom = max(1, zoom)
        offset = .zero
        let point = position(coordinate)
        offset = CGPoint(x: bounds.midX - point.x, y: bounds.midY - point.y)
        setNeedsDisplay()
    }

    override func draw(_ rect: CGRect) {
        guard let current = UIGraphicsGetCurrentContext() else { return }
        UIColor(red: 0.055, green: 0.13, blue: 0.18, alpha: 1).setFill()
        current.fill(bounds)
        drawGrid(in: current)
        if let route { drawRoute(route, in: current) }

        if demoStart != nil, let selected, selected.status == .airborne,
           let start = selected.projectedPosition(seconds: -90), let end = displayedPosition(of: selected) {
            current.saveGState()
            current.setStrokeColor(RadarStyle.ice.cgColor)
            current.setLineWidth(2)
            current.setLineDash(phase: 0, lengths: [4, 4])
            current.move(to: position(start))
            current.addLine(to: position(end))
            current.strokePath()
            current.restoreGState()
        }

        for plane in aircraft where plane.icao24 != selected?.icao24 {
            guard let coordinate = displayedPosition(of: plane) else { continue }
            let point = position(coordinate)
            guard bounds.insetBy(dx: -20, dy: -20).contains(point) else { continue }
            draw(plane, at: point, in: current)
        }
        if let route { drawAirportLabels(route, in: current) }
        if let selected, let coordinate = displayedPosition(of: selected) {
            let point = position(coordinate)
            if bounds.insetBy(dx: -20, dy: -20).contains(point) {
                draw(selected, at: point, in: current)
            }
        }
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.monospacedSystemFont(ofSize: 9, weight: .semibold),
            .foregroundColor: RadarStyle.muted
        ]
        (note as NSString).draw(at: CGPoint(x: 11, y: bounds.height - 21), withAttributes: attributes)
    }

    private func drawRoute(_ route: FlightRoute, in context: CGContext) {
        context.saveGState()
        context.setStrokeColor(UIColor.systemYellow.cgColor)
        context.setLineWidth(3)
        context.move(to: position(route.origin.coordinate))
        context.addLine(to: position(route.destination.coordinate))
        context.strokePath()
        context.restoreGState()
    }

    private func drawAirportLabels(_ route: FlightRoute, in context: CGContext) {
        context.saveGState()
        for (role, airport) in [("From", route.origin), ("To", route.destination)] {
            let point = position(airport.coordinate)
            guard bounds.insetBy(dx: -10, dy: -10).contains(point) else { continue }
            let text = "\(role) \(airport.code)" as NSString
            let style: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 11, weight: .bold), .foregroundColor: RadarStyle.background
            ]
            let size = text.size(withAttributes: style)
            let left = point.x - size.width - 19
            let right = point.x + 7
            let x = left > 3 && (point.x < bounds.midX || right + size.width + 15 > bounds.width) ? left : right
            let rect = CGRect(x: max(3, min(x, bounds.width - size.width - 15)),
                              y: point.y - 11, width: size.width + 12, height: 22)
            UIColor.systemYellow.setFill()
            context.fillEllipse(in: CGRect(x: point.x - 4, y: point.y - 4, width: 8, height: 8))
            UIBezierPath(roundedRect: rect, cornerRadius: 6).fill()
            text.draw(at: CGPoint(x: rect.minX + 6, y: rect.midY - size.height / 2), withAttributes: style)
        }
        context.restoreGState()
    }

    private func drawGrid(in context: CGContext) {
        let center = CGPoint(x: bounds.midX + offset.x, y: bounds.midY + offset.y)
        let step = max(38, 58 * zoom)
        context.setStrokeColor(RadarStyle.ice.withAlphaComponent(0.16).cgColor)
        context.setLineWidth(0.6)
        for x in stride(from: center.x.truncatingRemainder(dividingBy: step), to: bounds.width, by: step) {
            context.move(to: CGPoint(x: x, y: 0))
            context.addLine(to: CGPoint(x: x, y: bounds.height))
        }
        for y in stride(from: center.y.truncatingRemainder(dividingBy: step), to: bounds.height, by: step) {
            context.move(to: CGPoint(x: 0, y: y))
            context.addLine(to: CGPoint(x: bounds.width, y: y))
        }
        context.strokePath()
    }

    private func draw(_ aircraft: Aircraft, at point: CGPoint, in context: CGContext) {
        let highlighted = selected?.icao24 == aircraft.icao24
        let size: CGFloat = highlighted ? 23 : 17
        let tint = highlighted ? RadarStyle.ice : RadarStyle.accent
        if highlighted {
            RadarStyle.background.withAlphaComponent(0.89).setFill()
            context.fillEllipse(in: CGRect(x: point.x - 16, y: point.y - 16, width: 32, height: 32))
        }
        context.saveGState()
        context.translateBy(x: point.x, y: point.y)
        context.rotate(by: CGFloat((aircraft.trueTrack ?? 0) - 90) * .pi / 180)
        UIImage(systemName: "airplane")?.withTintColor(tint, renderingMode: .alwaysOriginal)
            .draw(in: CGRect(x: -size / 2, y: -size / 2, width: size, height: size))
        context.restoreGState()
        if highlighted {
            let attributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.monospacedSystemFont(ofSize: 10, weight: .bold), .foregroundColor: tint
            ]
            let name = aircraft.name as NSString
            let x = min(max(3, point.x + 15), max(3, bounds.width - name.size(withAttributes: attributes).width - 5))
            name.draw(at: CGPoint(x: x, y: point.y + 9), withAttributes: attributes)
        }
    }

    private func position(_ coordinate: CLLocationCoordinate2D) -> CGPoint {
        let range = region.bounds ?? (south: -90.0, west: -180.0, north: 90.0, east: 180.0)
        let x = (coordinate.longitude - range.west) / (range.east - range.west)
        let y = (range.north - coordinate.latitude) / (range.north - range.south)
        let padding: CGFloat = 30
        return CGPoint(x: bounds.midX + (x - 0.5) * max(0, bounds.width - 2 * padding) * zoom + offset.x,
                       y: bounds.midY + (y - 0.5) * max(0, bounds.height - 2 * padding) * zoom + offset.y)
    }

    @objc private func selectPoint(_ gesture: UITapGestureRecognizer) {
        let touch = gesture.location(in: self)
        let nearest = aircraft.compactMap { plane -> (Aircraft, CGFloat)? in
            guard let coordinate = displayedPosition(of: plane) else { return nil }
            let point = position(coordinate)
            return (plane, hypot(point.x - touch.x, point.y - touch.y))
        }.min { $0.1 < $1.1 }
        if let nearest, nearest.1 < 30 { onSelect?(nearest.0) }
    }

    @objc private func pan(_ gesture: UIPanGestureRecognizer) {
        let delta = gesture.translation(in: self)
        offset = CGPoint(x: offset.x + delta.x, y: offset.y + delta.y)
        gesture.setTranslation(.zero, in: self)
        setNeedsDisplay()
    }

    @objc private func pinch(_ gesture: UIPinchGestureRecognizer) {
        zoom = min(14, max(0.7, zoom * gesture.scale))
        gesture.scale = 1
        setNeedsDisplay()
    }
}

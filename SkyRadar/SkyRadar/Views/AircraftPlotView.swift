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
    var onSelect: ((Aircraft) -> Void)?

    override func awakeFromNib() {
        super.awakeFromNib()
        isOpaque = true
        addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(selectPoint)))
        addGestureRecognizer(UIPanGestureRecognizer(target: self, action: #selector(pan)))
        addGestureRecognizer(UIPinchGestureRecognizer(target: self, action: #selector(pinch)))
        accessibilityLabel = "Offline aircraft coordinate grid"
    }

    func configure(aircraft: [Aircraft], region: AircraftRegion, selected: Aircraft?, source: DataSource?) {
        if self.region != region { zoom = 1; offset = .zero }
        self.aircraft = aircraft
        self.region = region
        self.selected = selected
        note = source.map { $0.rawValue.uppercased() + " · " } ?? ""
        note += "OFFLINE COORDINATE GRID"
        setNeedsDisplay()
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

        for plane in aircraft {
            guard let coordinate = plane.coordinate else { continue }
            let point = position(coordinate)
            guard bounds.insetBy(dx: -20, dy: -20).contains(point) else { continue }
            draw(plane, at: point, in: current)
        }
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.monospacedSystemFont(ofSize: 9, weight: .semibold),
            .foregroundColor: RadarStyle.muted
        ]
        (note as NSString).draw(at: CGPoint(x: 11, y: bounds.height - 21), withAttributes: attributes)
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
            tint.withAlphaComponent(0.16).setFill()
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
            guard let coordinate = plane.coordinate else { return nil }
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

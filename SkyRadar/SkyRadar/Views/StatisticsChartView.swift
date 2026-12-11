import UIKit

final class StatisticsChartView: UIView {
    enum Chart {
        case status(airborne: Int, ground: Int, unknown: Int)
        case altitude([Int])
        case country([(name: String, count: Int)])
    }

    private var chart: Chart?

    func set(_ chart: Chart) {
        self.chart = chart
        isAccessibilityElement = true
        switch chart {
        case .status(let air, let ground, let unknown):
            accessibilityLabel = "Aircraft status. Airborne \(air), on ground \(ground), unknown \(unknown)."
        case .altitude(let counts):
            accessibilityLabel = zip(["Ground", "Below 10,000 feet", "10,000 to 20,000 feet", "20,000 to 30,000 feet", "30,000 feet and above"], counts)
                .map { "\($0.0) \($0.1)" }.joined(separator: ", ")
        case .country(let countries):
            accessibilityLabel = countries.map { "\($0.name) \($0.count)" }.joined(separator: ", ")
        }
        setNeedsDisplay()
    }

    override func draw(_ rect: CGRect) {
        guard let chart, let context = UIGraphicsGetCurrentContext() else { return }
        switch chart {
        case .status(let air, let ground, let unknown): drawStatus(air, ground, unknown, in: context)
        case .altitude(let counts): drawAltitude(counts)
        case .country(let countries): drawCountries(countries)
        }
    }

    private func drawStatus(_ air: Int, _ ground: Int, _ unknown: Int, in context: CGContext) {
        let center = CGPoint(x: 41, y: bounds.midY)
        let start = -CGFloat.pi / 2
        let known = air + ground
        let fraction = known == 0 ? 0 : Double(air) / Double(known)
        ring(center, from: start, to: start + 2 * .pi, color: RadarStyle.raised, in: context)
        if fraction > 0 {
            ring(center, from: start, to: start + 2 * .pi * fraction, color: RadarStyle.accent, in: context)
        }
        let percent = known > 0 ? fraction.formatted(.percent) : "N/A"
        text(percent, in: CGRect(x: 3, y: center.y - 10, width: 76, height: 20), size: 15, alignment: .center, color: RadarStyle.text)
        let rows = [("Airborne", air), ("On Ground", ground), ("Unknown", unknown)]
        for (index, entry) in rows.enumerated() {
            let y = 10 + CGFloat(index) * 24
            text(entry.0, in: CGRect(x: 91, y: y, width: bounds.width - 145, height: 20), size: 12)
            text(entry.1.formatted(), in: CGRect(x: bounds.width - 50, y: y, width: 48, height: 20), size: 12, alignment: .right, color: RadarStyle.text)
        }
    }

    private func ring(_ center: CGPoint, from: CGFloat, to: CGFloat, color: UIColor, in context: CGContext) {
        context.setLineWidth(8)
        context.setStrokeColor(color.cgColor)
        context.addArc(center: center, radius: 31, startAngle: from, endAngle: to, clockwise: false)
        context.strokePath()
    }

    private func drawAltitude(_ counts: [Int]) {
        let labels = ["Ground", "<10k ft", "10–20k", "20–30k", "30k+"]
        let maxCount = CGFloat(max(1, counts.max() ?? 0))
        let width = bounds.width / 5
        for (index, value) in counts.enumerated() {
            let x = CGFloat(index) * width
            let height = CGFloat(value) / maxCount * 64
            bar(CGRect(x: x + width * 0.18, y: 81 - height, width: width * 0.64, height: height))
            text(value.formatted(), in: CGRect(x: x, y: 65 - height, width: width, height: 16), size: 10, alignment: .center)
            text(labels[index], in: CGRect(x: x, y: 88, width: width, height: 15), size: 10, alignment: .center)
        }
    }

    private func drawCountries(_ countries: [(name: String, count: Int)]) {
        guard !countries.isEmpty else {
            text("No aircraft to chart", in: bounds.insetBy(dx: 0, dy: 14), size: 12)
            return
        }
        let peak = CGFloat(max(1, countries.map(\.count).max() ?? 1))
        let labelWidth = bounds.width * 0.34
        let maximumWidth = max(0, bounds.width - labelWidth - 55)
        for (index, item) in countries.enumerated() {
            let y = CGFloat(index) * 25 + 5
            text(item.name, in: CGRect(x: 0, y: y, width: labelWidth - 7, height: 19), size: 11)
            bar(CGRect(x: labelWidth, y: y + 7, width: maximumWidth, height: 4), color: RadarStyle.raised)
            bar(CGRect(x: labelWidth, y: y + 7, width: maximumWidth * CGFloat(item.count) / peak, height: 4))
            text(item.count.formatted(), in: CGRect(x: bounds.width - 48, y: y, width: 47, height: 18), size: 11, alignment: .right)
        }
    }

    private func bar(_ rect: CGRect, color: UIColor = RadarStyle.accent) {
        guard rect.width > 0, rect.height > 0 else { return }
        color.setFill()
        UIBezierPath(roundedRect: rect, cornerRadius: 3).fill()
    }

    private func text(_ value: String, in rect: CGRect, size: CGFloat, alignment: NSTextAlignment = .left,
                      color: UIColor = RadarStyle.muted) {
        let style = NSMutableParagraphStyle()
        style.alignment = alignment
        style.lineBreakMode = .byTruncatingTail
        (value as NSString).draw(in: rect, withAttributes: [
            .font: UIFont.systemFont(ofSize: size, weight: .medium), .foregroundColor: color, .paragraphStyle: style
        ])
    }
}

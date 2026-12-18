import UIKit

final class RouteRow: UIStackView {
    @IBOutlet private weak var departure: UILabel!
    @IBOutlet private weak var arrival: UILabel!

    func display(_ route: FlightRoute?) {
        isHidden = route == nil
        guard let route else { return }
        departure.attributedText = text(for: route.origin, alignment: .left)
        arrival.attributedText = text(for: route.destination, alignment: .right)
        departure.accessibilityLabel = "From \(route.origin.city), \(route.origin.code)"
        arrival.accessibilityLabel = "To \(route.destination.city), \(route.destination.code)"
    }

    private func text(for airport: RouteAirport, alignment: NSTextAlignment) -> NSAttributedString {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = alignment
        paragraph.lineBreakMode = .byTruncatingTail
        let text = NSMutableAttributedString(string: airport.code, attributes: [
            .font: UIFont.systemFont(ofSize: 21, weight: .bold),
            .foregroundColor: UIColor.systemYellow, .paragraphStyle: paragraph
        ])
        text.append(NSAttributedString(string: "\n" + airport.city, attributes: [
            .font: UIFont.systemFont(ofSize: 13, weight: .medium),
            .foregroundColor: RadarStyle.text, .paragraphStyle: paragraph
        ]))
        return text
    }
}

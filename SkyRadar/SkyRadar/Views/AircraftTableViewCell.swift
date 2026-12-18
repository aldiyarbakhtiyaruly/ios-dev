import UIKit

final class AircraftTableViewCell: UITableViewCell {
    @IBOutlet private weak var aircraftName: UILabel!
    @IBOutlet private weak var subtitle: UILabel!
    @IBOutlet private weak var departure: UILabel!
    @IBOutlet private weak var arrival: UILabel!
    @IBOutlet private weak var status: UILabel!
    @IBOutlet private weak var bookmark: UIImageView!
    @IBOutlet private weak var note: UILabel!
    @IBOutlet private weak var planeIcon: UIImageView!

    private let lookup = FlightRouteLookup()

    func configure(aircraft: Aircraft, source: DataSource, saved: Bool,
                   statusText: String? = nil, noteText: String? = nil) {
        lookup.cancel()
        status.text = statusText ?? (aircraft.status == .airborne ? "In flight" : aircraft.status.rawValue)
        status.textColor = statusText == "Unavailable" || statusText == "Cached" ? RadarStyle.muted
            : RadarStyle.statusColor(aircraft.status)
        bookmark.image = UIImage(systemName: saved ? "bookmark.fill" : "bookmark")
        bookmark.tintColor = saved ? RadarStyle.ice : RadarStyle.muted
        planeIcon.tintColor = statusText == "Unavailable" ? RadarStyle.muted : RadarStyle.accent
        isAccessibilityElement = true
        lookup.select(aircraft, source: source, inList: true) { [weak self] in
            self?.display(aircraft, source: source, noteText: noteText)
        }
    }

    private func display(_ aircraft: Aircraft, source: DataSource, noteText: String?) {
        let route = lookup.route
        let timing = route.map { FlightTiming(plane: aircraft, route: $0, source: source) }
        aircraftName.text = route?.callsignIata ?? aircraft.name
        subtitle.text = route.map { "\($0.origin.city) → \($0.destination.city)" } ?? lookup.message
        departure.text = timing?.departureText ?? "—"
        arrival.text = timing?.arrivalText ?? "—"
        note.text = [timing?.shortCaption, noteText].compactMap { $0 }.joined(separator: " · ")
        accessibilityLabel = [aircraftName.text, subtitle.text, "Departure", departure.text,
                              "Arrival", arrival.text, status.text, note.text]
            .compactMap { $0 }.joined(separator: ", ")
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        lookup.cancel()
        accessibilityLabel = nil
        bookmark.image = nil
        note.text = nil
        subtitle.text = nil
        departure.text = nil
        arrival.text = nil
    }
}

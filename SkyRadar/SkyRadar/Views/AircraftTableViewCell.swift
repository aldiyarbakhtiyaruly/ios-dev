import UIKit

final class AircraftTableViewCell: UITableViewCell {
    @IBOutlet private weak var aircraftName: UILabel!
    @IBOutlet private weak var subtitle: UILabel!
    @IBOutlet private weak var altitude: UILabel!
    @IBOutlet private weak var speed: UILabel!
    @IBOutlet private weak var status: UILabel!
    @IBOutlet private weak var bookmark: UIImageView!
    @IBOutlet private weak var note: UILabel!
    @IBOutlet private weak var planeIcon: UIImageView!

    func configure(aircraft: Aircraft, settings: AppSettings, saved: Bool,
                   statusText: String? = nil, noteText: String? = nil) {
        aircraftName.text = aircraft.name
        subtitle.text = "\(aircraft.icao24.uppercased()) · \(aircraft.country)"
        altitude.text = settings.altitude(aircraft.barometricAltitude)
        speed.text = settings.speed(aircraft.velocity)
        status.text = statusText ?? aircraft.status.rawValue
        status.textColor = statusText == "Unavailable" || statusText == "Cached" ? RadarStyle.muted
            : RadarStyle.statusColor(aircraft.status)
        bookmark.image = UIImage(systemName: saved ? "bookmark.fill" : "bookmark")
        bookmark.tintColor = saved ? RadarStyle.ice : RadarStyle.muted
        planeIcon.tintColor = statusText == "Unavailable" ? RadarStyle.muted : RadarStyle.accent
        note.text = noteText
        note.alpha = noteText == nil ? 0 : 1
        accessibilityLabel = [aircraft.name, subtitle.text, altitude.text, speed.text, status.text, noteText]
            .compactMap { $0 }.joined(separator: ", ")
        isAccessibilityElement = true
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        accessibilityLabel = nil
        bookmark.image = nil
        note.text = nil
    }
}

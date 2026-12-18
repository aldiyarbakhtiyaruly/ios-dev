import UIKit

final class RadarMetrics: UIStackView {
    @IBOutlet private weak var firstTitle: UILabel!
    @IBOutlet private weak var secondTitle: UILabel!
    @IBOutlet private weak var thirdTitle: UILabel!
    @IBOutlet private weak var firstValue: UILabel!
    @IBOutlet private weak var secondValue: UILabel!
    @IBOutlet private weak var thirdValue: UILabel!

    func display(timing: FlightTiming?) {
        firstTitle.text = "DEPARTURE"
        secondTitle.text = "ARRIVAL"
        thirdTitle.text = "DISTANCE LEFT"
        firstValue.text = timing?.departureText ?? "—"
        secondValue.text = timing?.arrivalText ?? "—"
        thirdValue.text = timing?.remaining.map { "\($0.formatted()) km" } ?? "—"
    }
}

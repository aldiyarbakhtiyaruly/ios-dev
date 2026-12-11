import UIKit

final class StatisticsViewController: FilterableAircraftViewController {
    @IBOutlet private weak var regionButton: UIButton!
    @IBOutlet private weak var updatedLabel: UILabel!
    @IBOutlet private weak var totalLabel: UILabel!
    @IBOutlet private weak var speedLabel: UILabel!
    @IBOutlet private weak var altitudeLabel: UILabel!
    @IBOutlet private weak var airborneLabel: UILabel!
    @IBOutlet private weak var statusChart: StatisticsChartView!
    @IBOutlet private weak var altitudeChart: StatisticsChartView!
    @IBOutlet private weak var countryChart: StatisticsChartView!
    @IBOutlet private weak var climbingLabel: UILabel!
    @IBOutlet private weak var descendingLabel: UILabel!
    @IBOutlet private weak var levelLabel: UILabel!
    @IBOutlet private weak var unknownLabel: UILabel!

    // MARK: - Dashboard

    override func updateScreen() {
        let stats = AircraftStatistics(store.aircraft)
        let hasSnapshot = store.snapshot != nil
        regionButton.setTitle(store.filter.region.rawValue + " ⌄", for: .normal)
        updatedLabel.text = RadarStyle.snapshotLabel(store.snapshot)
        totalLabel.text = hasSnapshot ? stats.total.formatted() : "N/A"
        speedLabel.text = store.settings.speed(stats.averageSpeed)
        altitudeLabel.text = store.settings.altitude(stats.averageAltitude)
        let percentage = stats.airborneFraction.map { $0.formatted(.percent.precision(.fractionLength(1))) }
        airborneLabel.text = percentage ?? "N/A"

        statusChart.set(.status(airborne: stats.airborne, ground: stats.onGround, unknown: stats.unknownStatus))
        altitudeChart.set(.altitude(stats.altitudeBands))
        let countries = stats.countries
        var top = Array(countries.prefix(3))
        if countries.count > 3 { top.append(("Other", countries.dropFirst(3).reduce(0) { $0 + $1.count })) }
        countryChart.set(.country(top))
        let activities: [(VerticalActivity, UILabel)] = [
            (.climbing, climbingLabel), (.descending, descendingLabel), (.level, levelLabel), (.unknown, unknownLabel)
        ]
        for (type, label) in activities {
            label.text = hasSnapshot ? (stats.activity[type] ?? 0).formatted() : "N/A"
        }
        climbingLabel.textColor = RadarStyle.green
        descendingLabel.textColor = RadarStyle.ice
        unknownLabel.textColor = RadarStyle.muted
    }
}

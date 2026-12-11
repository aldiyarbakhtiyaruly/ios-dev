import UIKit

final class FilterViewController: UIViewController {
    @IBOutlet private weak var firstRegions: UISegmentedControl!
    @IBOutlet private weak var secondRegions: UISegmentedControl!
    @IBOutlet private weak var statusControl: UISegmentedControl!
    @IBOutlet private weak var altitudeSlider: UISlider!
    @IBOutlet private weak var speedSlider: UISlider!
    @IBOutlet private weak var altitudeValue: UILabel!
    @IBOutlet private weak var speedValue: UILabel!
    @IBOutlet private weak var sortControl: UISegmentedControl!
    @IBOutlet private weak var applyButton: UIButton!

    weak var delegate: AircraftFilterDelegate?
    var filter = AircraftFilter()

    // MARK: - Form

    override func viewDidLoad() {
        super.viewDidLoad()
        updateControls()
    }

    private func updateControls() {
        let regionIndex = AircraftRegion.allCases.firstIndex(of: filter.region) ?? 1
        firstRegions.selectedSegmentIndex = regionIndex < 3 ? regionIndex : UISegmentedControl.noSegment
        secondRegions.selectedSegmentIndex = regionIndex >= 3 ? regionIndex - 3 : UISegmentedControl.noSegment
        statusControl.selectedSegmentIndex = AircraftFilter.Status.allCases.firstIndex(of: filter.status) ?? 0
        sortControl.selectedSegmentIndex = AircraftFilter.Sort.allCases.firstIndex(of: filter.sort) ?? 1
        altitudeSlider.value = filter.maximumAltitude.map(Float.init) ?? altitudeSlider.maximumValue
        speedSlider.value = filter.maximumSpeed.map(Float.init) ?? speedSlider.maximumValue
        updateSummary()
    }

    private func updateSummary() {
        let store = AircraftStore.shared
        altitudeValue.text = filter.maximumAltitude.map { store.settings.altitude($0) } ?? "Any altitude"
        speedValue.text = filter.maximumSpeed.map { store.settings.speed($0) } ?? "Any speed"
        if let snapshot = store.snapshot, filter.region == snapshot.region {
            applyButton.setTitle("Apply Filters · \(filter.apply(to: snapshot.aircraft).count) aircraft", for: .normal)
        } else {
            applyButton.setTitle("Apply Filters", for: .normal)
        }
    }

    // MARK: - Actions

    @IBAction private func regionChanged(_ sender: UISegmentedControl) {
        guard sender.selectedSegmentIndex >= 0 else { return }
        let offset = sender === firstRegions ? 0 : 3
        filter.region = AircraftRegion.allCases[sender.selectedSegmentIndex + offset]
        updateControls()
    }

    @IBAction private func optionsChanged(_ sender: UIControl) {
        filter.status = AircraftFilter.Status.allCases[statusControl.selectedSegmentIndex]
        filter.sort = AircraftFilter.Sort.allCases[sortControl.selectedSegmentIndex]
        filter.maximumAltitude = maximum(from: altitudeSlider, step: 100)
        filter.maximumSpeed = maximum(from: speedSlider, step: 5)
        updateSummary()
    }

    private func maximum(from slider: UISlider, step: Float) -> Double? {
        guard slider.value < slider.maximumValue else { return nil }
        return Double((slider.value / step).rounded(.down) * step)
    }

    @IBAction private func reset(_ sender: UIButton) {
        filter = AircraftFilter(region: filter.region)
        updateControls()
    }

    @IBAction private func close(_ sender: UIButton) { dismiss(animated: true) }

    @IBAction private func apply(_ sender: UIButton) {
        delegate?.filterViewController(self, didApply: filter)
        dismiss(animated: true)
    }
}

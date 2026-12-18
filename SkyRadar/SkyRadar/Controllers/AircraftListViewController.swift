import UIKit

final class AircraftListViewController: FilterableAircraftViewController {
    @IBOutlet private weak var aircraftTable: UITableView!
    @IBOutlet private weak var countLabel: UILabel!
    @IBOutlet private weak var sortButton: UIButton!
    @IBOutlet private weak var regionButton: UIButton!
    @IBOutlet private weak var statusControl: UISegmentedControl!
    @IBOutlet private weak var updatedLabel: UILabel!
    @IBOutlet private weak var statePanel: UIView!
    @IBOutlet private weak var stateRegion: UILabel!
    @IBOutlet private weak var loadingRow: UIStackView!
    @IBOutlet private weak var spinner: UIActivityIndicatorView!
    @IBOutlet private weak var loadingText: UILabel!
    @IBOutlet private weak var skeleton: UIStackView!
    @IBOutlet private weak var stateMessage: UIStackView!
    @IBOutlet private weak var stateIcon: UIImageView!
    @IBOutlet private weak var stateTitle: UILabel!
    @IBOutlet private weak var stateDescription: UILabel!
    @IBOutlet private weak var stateMeta: UILabel!
    @IBOutlet private weak var statePrimaryButton: UIButton!
    @IBOutlet private weak var stateSecondaryButton: UIButton!

    private var rows: [Aircraft] = []

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        aircraftTable.dataSource = self
        aircraftTable.delegate = self
        let refreshControl = UIRefreshControl()
        refreshControl.addTarget(self, action: #selector(pullToRefresh), for: .valueChanged)
        aircraftTable.refreshControl = refreshControl
    }

    // MARK: - Rendering

    override func updateScreen() {
        rows = store.filtered
        let region = store.filter.region.rawValue
        regionButton.setTitle(region + " ⌄", for: .normal)
        stateRegion.text = store.isPreviewingState ? region + " · Demo state preview" : region
        countLabel.text = "\(rows.count) aircraft"
        sortButton.setTitle("↕ " + store.filter.sort.rawValue, for: .normal)
        statusControl.selectedSegmentIndex = AircraftFilter.Status.allCases.firstIndex(of: store.filter.status) ?? 0
        updatedLabel.text = RadarStyle.snapshotLabel(store.snapshot) + " · OpenSky Network"
        aircraftTable.reloadData()

        switch store.state {
        case .idle, .loading:
            showLoading()
        case .ready:
            if rows.isEmpty { showEmpty() }
            else { showTable() }
        case .failed(let error):
            showError(error)
        }
    }

    private func showLoading() {
        statePanel.isHidden = !rows.isEmpty
        loadingRow.isHidden = false
        skeleton.isHidden = false
        stateMessage.isHidden = true
        loadingText.text = "Loading aircraft data…"
        spinner.startAnimating()
    }

    private func stopLoading() {
        aircraftTable.refreshControl?.endRefreshing()
        spinner.stopAnimating()
        loadingRow.isHidden = true
        skeleton.isHidden = true
    }

    private func showTable() {
        stopLoading()
        statePanel.isHidden = true
    }

    private func showEmpty() {
        showMessage(icon: "dot.radiowaves.left.and.right", title: "No aircraft found",
            detail: "Try selecting another region or changing your filters.")
        stateMeta.text = RadarStyle.snapshotLabel(store.snapshot)
        statePrimaryButton.isHidden = false
        statePrimaryButton.setTitle("Change Region", for: .normal)
        stateSecondaryButton.isHidden = false
        stateSecondaryButton.setTitle("Clear Filters", for: .normal)
    }

    private func showError(_ error: APIError) {
        showMessage(icon: error.icon, title: error.title, detail: error.message)
        var lines = ["Last successful update · " + RadarStyle.timestamp(store.lastSuccessfulUpdate)]
        if case .rateLimited(let date, let remaining) = error {
            if let remaining { lines.append("Remaining API credits · \(remaining)") }
            if let date { lines.append("Retry after · " + RadarStyle.timestamp(date)) }
            statePrimaryButton.isHidden = !store.isPreviewingState
            statePrimaryButton.setTitle("Return to Demo", for: .normal)
            stateSecondaryButton.setTitle("View Cached Aircraft", for: .normal)
        } else {
            statePrimaryButton.isHidden = false
            statePrimaryButton.setTitle("Try Again", for: .normal)
            stateSecondaryButton.setTitle("View Cached Data", for: .normal)
        }
        if let cached = store.cached { lines.append("\(cached.aircraft.count) cached aircraft") }
        stateMeta.text = lines.joined(separator: "\n")
        stateSecondaryButton.isHidden = store.cached == nil
    }

    private func showMessage(icon: String, title: String, detail: String) {
        stopLoading()
        statePanel.isHidden = false
        stateMessage.isHidden = false
        stateIcon.image = UIImage(systemName: icon)
        stateTitle.text = title
        stateDescription.text = detail
    }

    // MARK: - Actions

    @objc private func pullToRefresh() { store.refresh() }

    @IBAction private func openSearch(_ sender: UIButton) {
        performSegue(withIdentifier: "ShowSearch", sender: self)
    }

    @IBAction private func statusChanged(_ sender: UISegmentedControl) {
        var filter = store.filter
        filter.status = AircraftFilter.Status.allCases[sender.selectedSegmentIndex]
        store.apply(filter)
    }

    @IBAction private func chooseSort(_ sender: UIButton) {
        let alert = UIAlertController(title: "Sort by", message: nil, preferredStyle: .actionSheet)
        for sort in AircraftFilter.Sort.allCases {
            alert.addAction(UIAlertAction(title: sort.rawValue, style: .default) { [weak self] _ in
                guard let self else { return }
                var filter = self.store.filter
                filter.sort = sort
                self.store.apply(filter)
            })
        }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.popoverPresentationController?.sourceView = sender
        present(alert, animated: true)
    }

    @IBAction private func statePrimary(_ sender: UIButton) {
        if case .failed = store.state { store.refresh() }
        else { chooseRegion() }
    }

    @IBAction private func stateSecondary(_ sender: UIButton) {
        if case .failed = store.state { store.showCache() }
        else { store.apply(AircraftFilter(region: store.filter.region)) }
    }
}

// MARK: - Table view

extension AircraftListViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { rows.count }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = RadarStyle.cell(in: tableView, indexPath: indexPath) else { return UITableViewCell() }
        let aircraft = rows[indexPath.row]
        cell.configure(aircraft: aircraft, source: store.snapshot?.source ?? .cached, saved: store.bookmarks.contains(aircraft.icao24))
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        open(rows[indexPath.row])
    }
}

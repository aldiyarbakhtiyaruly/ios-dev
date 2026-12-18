import UIKit

final class SearchViewController: AircraftBrowserViewController {
    @IBOutlet private weak var queryField: UITextField!
    @IBOutlet private weak var scopeLabel: UILabel!
    @IBOutlet private weak var recentCard: UIView!
    @IBOutlet private weak var resultsHeading: UILabel!
    @IBOutlet private weak var resultsCount: UILabel!
    @IBOutlet private weak var emptyCard: UIView!
    @IBOutlet private weak var emptyLabel: UILabel!
    @IBOutlet private weak var aircraftTable: UITableView!
    @IBOutlet private weak var recentRow0: UIStackView!
    @IBOutlet private weak var recentRow1: UIStackView!
    @IBOutlet private weak var recentRow2: UIStackView!
    @IBOutlet private weak var recentRow3: UIStackView!
    @IBOutlet private weak var recentRow4: UIStackView!
    @IBOutlet private weak var recentRow5: UIStackView!
    @IBOutlet private weak var recentTerm0: UIButton!
    @IBOutlet private weak var recentTerm1: UIButton!
    @IBOutlet private weak var recentTerm2: UIButton!
    @IBOutlet private weak var recentTerm3: UIButton!
    @IBOutlet private weak var recentTerm4: UIButton!
    @IBOutlet private weak var recentTerm5: UIButton!

    private var results: [Aircraft] = []

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.largeTitleDisplayMode = .never
        aircraftTable.keyboardDismissMode = .onDrag
        aircraftTable.dataSource = self
        aircraftTable.delegate = self
    }

    // MARK: - Search

    override func updateScreen() {
        let query = (queryField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let recents = store.recents
        scopeLabel.text = "\(store.filter.region.rawValue) · \(store.snapshot?.source.rawValue ?? "No snapshot") · Loaded aircraft only"
        recentCard.isHidden = recents.isEmpty || !query.isEmpty
        let rows = [recentRow0, recentRow1, recentRow2, recentRow3, recentRow4, recentRow5]
        let terms = [recentTerm0, recentTerm1, recentTerm2, recentTerm3, recentTerm4, recentTerm5]
        for index in rows.indices {
            rows[index]?.isHidden = index >= recents.count
            terms[index]?.setTitle(index < recents.count ? recents[index] : nil, for: .normal)
        }
        let matches = store.aircraft.filter { FlightRouteLookup.matches($0, query: query) }
        results = query.isEmpty ? Array(matches.prefix(8)) : matches
        resultsHeading.text = query.isEmpty ? "Suggested aircraft" : "Matching aircraft"
        resultsCount.text = "\(results.count) results"
        emptyCard.isHidden = !results.isEmpty
        emptyLabel.text = query.isEmpty ? "No aircraft in the loaded snapshot." : "No results for “\(query)”."
        aircraftTable.reloadData()
    }

    @IBAction private func queryChanged(_ sender: UITextField) { updateScreen() }

    @IBAction private func submitQuery(_ sender: UITextField) {
        store.recordSearch(sender.text ?? "")
        sender.resignFirstResponder()
        updateScreen()
    }

    @IBAction private func cancel(_ sender: UIBarButtonItem) {
        navigationController?.popViewController(animated: true)
    }

    @IBAction private func clearHistory(_ sender: UIButton) {
        store.clearSearches()
        updateScreen()
    }

    @IBAction private func useRecent(_ sender: UIButton) {
        let recents = store.recents
        guard recents.indices.contains(sender.tag) else { return }
        queryField.text = recents[sender.tag]
        updateScreen()
    }

    @IBAction private func removeRecent(_ sender: UIButton) {
        let recents = store.recents
        guard recents.indices.contains(sender.tag) else { return }
        store.removeSearch(recents[sender.tag])
        updateScreen()
    }
}

// MARK: - Table view

extension SearchViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { results.count }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = RadarStyle.cell(in: tableView, indexPath: indexPath) else { return UITableViewCell() }
        let aircraft = results[indexPath.row]
        cell.configure(aircraft: aircraft, source: store.snapshot?.source ?? .cached, saved: store.bookmarks.contains(aircraft.icao24))
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let aircraft = results[indexPath.row]
        let query = queryField.text ?? ""
        store.recordSearch(query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? aircraft.name : query)
        view.endEditing(true)
        open(aircraft)
    }
}

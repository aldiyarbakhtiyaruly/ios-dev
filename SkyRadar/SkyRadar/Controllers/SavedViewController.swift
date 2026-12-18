import UIKit

final class SavedViewController: AircraftBrowserViewController {
    @IBOutlet private weak var searchField: UITextField!
    @IBOutlet private weak var countLabel: UILabel!
    @IBOutlet private weak var editButton: UIButton!
    @IBOutlet private weak var aircraftTable: UITableView!
    @IBOutlet private weak var emptyLabel: UILabel!

    private var rows: [SavedAircraft] = []
    private var available: Set<String> = []

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        aircraftTable.dataSource = self
        aircraftTable.delegate = self
        aircraftTable.keyboardDismissMode = .onDrag
    }

    override func updateScreen() {
        let saved = store.bookmarks.all
        let query = searchField.text ?? ""
        rows = saved.filter { FlightRouteLookup.matches($0.aircraft, query: query) }
        available = Set(store.aircraft.map(\.icao24))
        countLabel.text = query.isEmpty ? "\(saved.count) saved aircraft" : "\(rows.count) of \(saved.count) saved aircraft"
        emptyLabel.isHidden = !rows.isEmpty
        emptyLabel.text = saved.isEmpty ? "Bookmark an aircraft from its details to save it here." : "No saved aircraft match this search."
        editButton.isEnabled = !saved.isEmpty
        if saved.isEmpty { aircraftTable.setEditing(false, animated: false) }
        editButton.setTitle(aircraftTable.isEditing ? "Done" : "Edit", for: .normal)
        aircraftTable.reloadData()
    }

    // MARK: - Actions

    @IBAction private func openSettings(_ sender: UIBarButtonItem) {
        performSegue(withIdentifier: "ShowSettings", sender: self)
    }

    @IBAction private func queryChanged(_ sender: UITextField) { updateScreen() }

    @IBAction private func editSaved(_ sender: UIButton) {
        aircraftTable.setEditing(!aircraftTable.isEditing, animated: true)
        sender.setTitle(aircraftTable.isEditing ? "Done" : "Edit", for: .normal)
    }

    private func displaySource(for entry: SavedAircraft) -> DataSource {
        if entry.source == .demo { return .demo }
        return availability(of: entry) == "Available" ? .live : .cached
    }

    private func availability(of record: SavedAircraft) -> String {
        guard available.contains(record.aircraft.icao24), let source = store.snapshot?.source else {
            return "Unavailable"
        }
        switch (record.source, source) {
        case (.demo, .demo): return "Demo"
        case (.live, .live): return "Available"
        case (.live, .cached): return "Cached"
        default: return "Unavailable"
        }
    }
}

// MARK: - Table view

extension SavedViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { rows.count }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = RadarStyle.cell(in: tableView, indexPath: indexPath) else { return UITableViewCell() }
        let entry = rows[indexPath.row]
        cell.configure(aircraft: entry.aircraft, source: displaySource(for: entry), saved: true,
            statusText: availability(of: entry), noteText: displaySource(for: entry) == .cached ? "Last seen · " + RadarStyle.timestamp(entry.aircraft.contactDate) : nil)
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let entry = rows[indexPath.row]
        open(entry.aircraft, source: displaySource(for: entry))
    }

    func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle,
                   forRowAt indexPath: IndexPath) {
        guard editingStyle == .delete else { return }
        store.removeBookmark(rows[indexPath.row].aircraft.icao24)
    }
}

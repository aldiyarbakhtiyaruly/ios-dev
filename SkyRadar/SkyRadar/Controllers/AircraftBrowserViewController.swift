import UIKit

class AircraftBrowserViewController: UIViewController {
    let store = AircraftStore.shared
    var aircraftToOpen: Aircraft?
    var detailSource: DataSource?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.tintColor = RadarStyle.ice
        navigationController?.navigationBar.tintColor = RadarStyle.ice
        tabBarController?.tabBar.tintColor = RadarStyle.ice
        NotificationCenter.default.addObserver(self, selector: #selector(updateScreen),
            name: AircraftStore.didChange, object: store)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        updateScreen()
    }

    @objc func updateScreen() {}

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if let detail = segue.destination as? AircraftDetailViewController {
            detail.aircraft = aircraftToOpen
            detail.source = detailSource ?? store.snapshot?.source ?? .cached
        } else if let filters = segue.destination as? FilterViewController,
                  let delegate = self as? AircraftFilterDelegate {
            filters.filter = store.filter
            filters.delegate = delegate
            filters.modalPresentationStyle = .pageSheet
            filters.sheetPresentationController?.detents = [.large()]
            filters.sheetPresentationController?.prefersGrabberVisible = true
        }
    }

    func open(_ aircraft: Aircraft, source: DataSource? = nil) {
        aircraftToOpen = aircraft
        detailSource = source
        performSegue(withIdentifier: "ShowDetail", sender: self)
    }

    func chooseRegion() {
        let alert = UIAlertController(title: "Region", message: nil, preferredStyle: .actionSheet)
        for region in AircraftRegion.allCases {
            alert.addAction(UIAlertAction(title: region.rawValue, style: .default) { [weak self] _ in
                guard let self else { return }
                var filter = self.store.filter
                filter.region = region
                self.store.apply(filter)
            })
        }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.popoverPresentationController?.sourceView = view
        present(alert, animated: true)
    }
}

protocol AircraftFilterDelegate: AnyObject {
    func filterViewController(_ controller: FilterViewController, didApply filter: AircraftFilter)
}

class FilterableAircraftViewController: AircraftBrowserViewController, AircraftFilterDelegate {
    @IBAction private func openFilters(_ sender: Any) {
        performSegue(withIdentifier: "ShowFilters", sender: self)
    }

    @IBAction private func chooseRegion(_ sender: Any) { chooseRegion() }

    func filterViewController(_ controller: FilterViewController, didApply filter: AircraftFilter) {
        store.apply(filter)
    }
}

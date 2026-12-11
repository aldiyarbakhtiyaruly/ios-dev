# Architecture

## MVC responsibilities

| Owner | Files | Responsibility |
|---|---|---|
| Model | `Aircraft`, `AircraftResponse`, `AircraftRegion`, `AircraftFilter`, `AircraftStatistics`, `AppSettings`, `ScreenState` | Values, positional decoding, region bounds, filtering, units, and calculations |
| State and services | `AircraftStore`, `AircraftService`, `MockAircraftService`, `AircraftCache`, `SavedAircraftStore` | Request coordination, API response handling, offline fixture, and persistence |
| View | `Main.storyboard`, `LaunchScreen.storyboard`, `AircraftTableViewCell`, `AircraftPlotView`, `StatisticsChartView` | UIKit presentation and drawing inside storyboard frames |
| Controller | `Controllers/`, `SceneDelegate` | User actions, table data sources, navigation, and foreground refresh lifecycle |

## Request and presentation

1. `SceneDelegate` tells `AircraftStore` when the only window scene becomes active or inactive. The store starts the first load and schedules optional refresh while active.
2. `AircraftService` encodes the selected bounding box with URLComponents. Worldwide leaves the box absent. The URLSession completion validates HTTP and decodes JSON before dispatching its result to the main queue.
3. `AircraftResponse` reads the API envelope and each positional state vector. Its output is an array of `Aircraft` structs. Named-field Codable is then used to write cache files and saved snapshots.
4. The store chooses the live or mock service, tracks loading/errors, applies the result for the active request, and publishes a notification. Stale requests cannot replace the current screen’s snapshot.
5. Controllers read the state on the main thread. The list and radar use the active filters. Statistics use the entire selected-region snapshot. Search matches callsign, ICAO24, or country in the loaded snapshot.
6. Offline snapshots render positions in the coordinate grid. Live snapshots use MapKit. The data source travels with an aircraft through detail and radar focus.

## Navigation and persistence

- Forward passing uses a storyboard show segue. `AircraftBrowserViewController.prepare(for:sender:)` gives the detail screen the selected aircraft and its source.
- Backward passing uses the class-bound `AircraftFilterDelegate`. Filters holds it weakly and calls it before dismissing the sheet. The presenting controller applies the struct to the shared snapshot or requests a different region.
- `AircraftCache` uses FileManager for the application-support directory and one atomically written JSON snapshot per region. Report time and download time are stored separately.
- `SavedAircraftStore` uses a dictionary for aircraft snapshots and Swift Collections’ `OrderedSet` for insertion order and uniqueness. UserDefaults stores the encoded ordered records, settings, recent search strings, and any active cooldown.
- Real saved aircraft keep the latest known contact available to the app. Demo records are labeled and retain their source when opened later.

# SkyRadar — Live Flight Tracker

SkyRadar is a native UIKit app for browsing aircraft reported by OpenSky Network, checking routes and flight times, and saving aircraft for later.

- **Author** · Aldiyar Bakhtiyaruly
- **Platform** · iPhone, portrait, iOS 17 or later. Developed with Xcode 27.0.
- **Data** · [OpenSky Network REST API](https://openskynetwork.github.io/opensky-api/rest.html)

## Features

- Radar with regional MapKit browsing, heading-aware aircraft markers, selection, and a detail card.
- Visible flights use [adsbdb](https://www.adsbdb.com/) and [HexDB](https://hexdb.io/) to look up airports. The app checks the route against the latest position before displaying it. When available, Full route fits the aircraft and the airports on the map. Yellow connects the reported airports, including a stop if provided. Callsign assignments can change. Distance is straight-line from the last reported position, not a remaining flight plan or arrival prediction.
- Select an aircraft on Radar to see its track. A solid blue line connects up to 24 positions reported in the current session. The mint dashed segment shows a speed and course estimate for up to 120 seconds from the last position. Refresh manually or enable 60-second updates in Saved → Settings for longer observation.
- Details loads an attributed thumbnail by ICAO24 from [Planespotters.net](https://www.planespotters.net/photo/api). Tap the photo for the original. Missing photos, offline requests and demo aircraft keep the aircraft symbol.
- Aircraft list with status, sorting, filters, search, pull to refresh, and reusable cells.
- Flight details shows the airline when known, the aircraft model from [HexDB](https://hexdb.io/), route, times, approximate distance progress, photo and bookmark.
- Radar, Aircraft, Search, Saved and Flight details show departure and arrival fields. All 14 demo records have simulated times. A dash indicates missing information.
- SkyRadar has no general live schedule feed. A single, date-limited [FS7352 timetable](https://www.flight.info/FS7352) is bundled for 2 December 2026 through 27 March 2027 in Kazakhstan time. Scheduled times do not confirm takeoff or landing. Other eligible flights show rough estimates in the phone's time zone based on straight-line distance and speed at the last report. Estimates exclude taxi, turns, delays and speed changes. Missing or stale data can leave times unavailable.
- Regional snapshot statistics, saved aircraft, persistent units, and optional foreground refresh.
- Clearly labeled live, cached, and bundled demo data, with loading, empty, error, and rate-limit states.

## Build and run

1. Open `SkyRadar.xcodeproj` in Xcode and select the `SkyRadar` scheme.
2. Resolve packages while online. Xcode reads the committed pin for [Swift Collections](https://github.com/apple/swift-collections), version 1.4.1. `OrderedSet` keeps bookmarked ICAO24 IDs unique and in insertion order.
3. Pick an iPhone simulator and press **⌘R**. For a signed device run, select your development team in Signing & Capabilities.
4. Run XCTest with **⌘U**. See the [verification and screenshot checklist](docs/testing.md).

Live mode uses the supported anonymous OpenSky endpoint. OpenSky also documents OAuth2 client credentials for authenticated access. SkyRadar uses the anonymous allowance and reads credits from the response headers. The aircraft registration country is inferred from its ICAO address. Data may be delayed or incomplete and is for educational use.

## Offline defense

Build once while online so Swift Collections is available on the Mac. Select **Saved → Settings → Demo Mode** or add `-SkyRadarDemo` to the scheme’s launch arguments. Pick **Switzerland**. The demo radar simulates motion at 4× for two minutes. Tap Refresh to restart it. Open **SKY214**, bookmark it, use **View on Map**, and inspect Statistics. Search for **D0000C** for the missing-data case and choose **Kazakhstan** for the simulated **SKY851** flight from Almaty (ALA) to Astana (NQZ). Tap **Full route** to fit the airports or choose **On Ground** in Kazakhstan to demonstrate an empty list. The [defense guide](docs/defense_guide.md) includes the complete walkthrough.

## Architecture and study

The app uses MVC. Storyboards define layouts, navigation, outlets, and actions. Swift structs model aircraft, filters, settings, and statistics. The URLSession service and bundled mock conform to the same protocol. The store selects the active service and publishes changes to the UIKit controllers. JSON cache files are stored per region, while bookmarks, recents, and settings use UserDefaults.

- [Architecture and data flow](docs/architecture.md)
- [Requirements checklist](docs/requirements_checklist.md)
- [Defense guide in Russian](docs/defense_guide.md)
- [Learning notes in Russian](docs/learning_notes.md)

## Screenshots

### Passenger view

The Almaty → Astana demo shows airport codes, simulated times and flight progress. Live photos and model data depend on availability.

| Selected route | Flight details | Flight list |
| --- | --- | --- |
| <img src="docs/screenshots/15-route.png" alt="Almaty to Astana demo flight" width="230"> | <img src="docs/screenshots/16-passenger.png" alt="Passenger view with simulated times" width="230"> | <img src="docs/screenshots/17-departures.png" alt="Flight list with departure and arrival times" width="230"> |

### Original screen gallery

Captured on the iPhone 18 Pro simulator before the passenger view update. The launch image renders the actual launch storyboard in a Debug preview. The loading and error images also use labeled Debug previews.

| Launch | Radar | Aircraft | Details |
| --- | --- | --- | --- |
| <a href="docs/screenshots/01-launch.png"><img src="docs/screenshots/01-launch.png" alt="Launch" width="180"></a> | <a href="docs/screenshots/02-radar.png"><img src="docs/screenshots/02-radar.png" alt="Radar" width="180"></a> | <a href="docs/screenshots/03-aircraft.png"><img src="docs/screenshots/03-aircraft.png" alt="Aircraft" width="180"></a> | <a href="docs/screenshots/04-details.png"><img src="docs/screenshots/04-details.png" alt="Details" width="180"></a> |

| Search | Filters | Statistics | Saved |
| --- | --- | --- | --- |
| <a href="docs/screenshots/05-search.png"><img src="docs/screenshots/05-search.png" alt="Search" width="180"></a> | <a href="docs/screenshots/06-filters.png"><img src="docs/screenshots/06-filters.png" alt="Filters" width="180"></a> | <a href="docs/screenshots/07-statistics.png"><img src="docs/screenshots/07-statistics.png" alt="Statistics" width="180"></a> | <a href="docs/screenshots/08-saved.png"><img src="docs/screenshots/08-saved.png" alt="Saved" width="180"></a> |

| Settings | Loading | Empty | Connection Error |
| --- | --- | --- | --- |
| <a href="docs/screenshots/09-settings.png"><img src="docs/screenshots/09-settings.png" alt="Settings" width="180"></a> | <a href="docs/screenshots/10-loading.png"><img src="docs/screenshots/10-loading.png" alt="Loading" width="180"></a> | <a href="docs/screenshots/11-empty.png"><img src="docs/screenshots/11-empty.png" alt="Empty" width="180"></a> | <a href="docs/screenshots/12-network.png"><img src="docs/screenshots/12-network.png" alt="Connection Error" width="180"></a> |

| Rate Limit | Missing Data |
| --- | --- |
| <a href="docs/screenshots/13-rate-limit.png"><img src="docs/screenshots/13-rate-limit.png" alt="Rate Limit" width="180"></a> | <a href="docs/screenshots/14-missing.png"><img src="docs/screenshots/14-missing.png" alt="Missing Data" width="180"></a> |

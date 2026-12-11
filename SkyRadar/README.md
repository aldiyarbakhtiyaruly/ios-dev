# SkyRadar — Live Flight Tracker

SkyRadar is a native UIKit app for browsing aircraft reported by OpenSky Network, inspecting their latest measurements, and saving aircraft for later.

- **Author** · Aldiyar Bakhtiyaruly
- **Platform** · iPhone, portrait, iOS 17 or later. Developed with Xcode 27.0.
- **Data** · [OpenSky Network REST API](https://openskynetwork.github.io/opensky-api/rest.html)

## Features

- Radar with regional MapKit browsing, heading-aware aircraft markers, selection, and a detail card.
- Aircraft list with status, sorting, filters, search, pull to refresh, and reusable cells.
- Details with live map focus, bookmarks, and explicit unavailable fields.
- Regional snapshot statistics, saved aircraft, persistent units, and optional foreground refresh.
- Clearly labeled live, cached, and bundled demo data, with loading, empty, error, and rate-limit states.

## Build and run

1. Open `SkyRadar.xcodeproj` in Xcode and select the `SkyRadar` scheme.
2. Resolve packages while online. Xcode reads the committed pin for [Swift Collections](https://github.com/apple/swift-collections), version 1.4.1. `OrderedSet` keeps bookmarked ICAO24 IDs unique and in insertion order.
3. Pick an iPhone simulator and press **⌘R**. For a signed device run, select your development team in Signing & Capabilities.
4. Run XCTest with **⌘U**. See the [verification and screenshot checklist](docs/testing.md).

Live mode uses the supported anonymous OpenSky endpoint. OpenSky also documents OAuth2 client credentials for authenticated access. SkyRadar uses the anonymous allowance and reads credits from the response headers. The aircraft registration country is inferred from its ICAO address. Data may be delayed or incomplete and is for educational use.

## Offline defense

Build once while online so Swift Collections is available on the Mac. Select **Saved → Settings → Demo Mode** or add `-SkyRadarDemo` to the scheme’s launch arguments. Pick **Switzerland**. Open **SKY214**, bookmark it, use **View on Map**, and inspect Statistics. Search for **D0000C** for the missing-data case and choose **Kazakhstan** for an empty demo region. The [defense guide](docs/defense_guide.md) includes the complete walkthrough.

## Architecture and study

The app uses MVC. Storyboards define layouts, navigation, outlets, and actions. Swift structs model aircraft, filters, settings, and statistics. The URLSession service and bundled mock conform to the same protocol. The store selects the active service and publishes changes to the UIKit controllers. JSON cache files are stored per region, while bookmarks, recents, and settings use UserDefaults.

- [Architecture and data flow](docs/architecture.md)
- [Requirements checklist](docs/requirements_checklist.md)
- [Defense guide in Russian](docs/defense_guide.md)
- [Learning notes in Russian](docs/learning_notes.md)

## Screenshots

Captured on the iPhone 18 Pro simulator. The launch image renders the actual launch storyboard in a Debug preview. The loading and error images also use labeled Debug previews.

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

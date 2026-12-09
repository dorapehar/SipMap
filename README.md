# SipMap

SipMap is an iOS coffee journal and café discovery app I built for a university project using SwiftUI, SwiftData, and MapKit. I wanted a simple, personal way to keep track of the cafés I visit (especially when traveling) by logging individual drinks and pastries, saving photos, and seeing every spot pinned on a map. Even though this started as just a university project, I hope to continue developing it until I'm completely satisfied with it. 

## Features

### Core Features
* **Interactive World Map:** Shows every visited café as a custom coffee-cup pin color-coded by its 1–5 rating, along with a quick preview card and a counter of all the countries I've visited.
* **Café Discovery:** Uses CoreLocation to detect cafés right nearby (within a 75 m to 250 m radius), searches Apple Maps via MapKit, and lets you manually pin local spots that aren't listed on the map.
* **Visit Logging:** Logs the date and time, overall rating, individual ratings for each drink or food item ordered, personal tasting notes, and up to 5 photos.
* **Visits Journal & Favorites:** Organizes past visits chronologically by month with search, Newest/Oldest sorting, country filters, and a separate tab for favorite cafés.

### Secondary Features
* **Wishlist:** Lets you save cafés you want to try later and convert them into full visit logs in one tap.
* **Insights:** Displays total visits, overall average rating, a breakdown of visits by country, and an interactive monthly bar chart built with Swift Charts.
* **Animations:** Triggers a confetti effect when logging a café in a new country for the first time, paired with subtle button feedback.

## Built With

* **Swift & SwiftUI** for the user interface
* **SwiftData** for local persistence (`Cafe`, `Visit`, and `VisitPhoto` models with cascade delete rules and external storage for image data)
* **MapKit & CoreLocation** for live GPS tracking, nearby café lookup, search, and reverse geocoding
* **Swift Charts** for the monthly visit bar chart
* **PhotosUI** for multi-photo selection with custom JPEG downscaling (`1600px` max dimension)
* **Swift Package Manager Dependencies:**
  * [Pow](https://github.com/EmergeTools/Pow) for the save button pulse effect
  * [ConfettiSwiftUI](https://github.com/simibac/ConfettiSwiftUI) for the new-country confetti animation

## Project Files

- **SipMapApp.swift** — Sets up the app entry point and configures the local SwiftData database container.
- **ContentView.swift** — Handles navigation between the four main screens and renders the custom bottom tab bar.
- **Cafe.swift** — Defines the Cafe data model, coordinate helpers, and duplicate-prevention logic when saving locations.
- **Visit.swift** — Defines the Visit, OrderItem, and VisitPhoto data models for storing ratings, notes, and compressed photos.
- **LocationService.swift** — Manages CoreLocation GPS tracking and MapKit searches for nearby or named coffee shops.
- **MapHomeView.swift** — Renders the interactive map with rating-colored cafe pins, a bottom preview card, and the country counter.
- **CafeSearchView.swift** — Lets users pick a nearby detected cafe, search Apple Maps, or manually add an unlisted place.
- **VisitFormView.swift** — Provides the form for logging a new visit or editing an existing one, including photos and itemized orders.
- **VisitDetailView.swift** — Displays all details for a single logged visit with a photo gallery, editing, and deletion options.
- **VisitsListView.swift** — Lists all visits grouped by month with search and country filters, alongside the saved wishlist.
- **FavoritesView.swift** — Displays a filtered list of cafes marked as favorites.
- **StatsView.swift** — Shows overall visit totals, average ratings, country rankings, and a monthly bar chart.
- **Theme.swift** — Defines the app's color palette, rating colors, and flag emoji helpers. The color palette was chosen to have coffee colors. 
- **SharedComponents.swift** — Contains reusable UI cards, the interactive star rating picker, and the image downscaling helper.

## Getting Started

### Requirements
* Xcode 15.0 or newer
* iOS 17.0 or newer

### Running the Project
1. Clone this repository:
   ```bash
   git clone https://github.com/dorapehar/SipMap.git
   ```
2. Open `SipMap.xcodeproj` in Xcode.
3. Give Xcode a moment to fetch the Swift Package Manager dependencies (`Pow` and `ConfettiSwiftUI`).
4. Pick a simulator or connected iPhone and press **Run** (`Cmd + R`).
5. Allow **Location While Using App** when prompted so the nearby café search can find spots around you.

## Credits

* **App Icon:** Designed by Sofia on COFFEE CUPS Figma Community (https://www.figma.com/community/file/1338237008541369592/coffee-cups). It is a fantastic icon and tied the whole look of the app together. 

## Author
Dora Pehar-Ljoljic 

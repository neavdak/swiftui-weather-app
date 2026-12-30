<p align="center">
  <img src="MyApp/Assets.xcassets/AppIcon.appiconset/AppIcon-256.png" width="128" height="128" alt="Weather App Icon" />
</p>

# SwiftUI Weather App

A clean, multiplatform **SwiftUI** weather app for **macOS** and **iOS** powered by the free [Open-Meteo API](https://open-meteo.com/) — no API key required.

## Features

- **Live Current Weather:** Real-time temperature, weather conditions, humidity, and wind speed.
- **Worldwide City Search:** Search any city on Earth using Open-Meteo's Geocoding API with `async`/`await` debouncing.
- **7-Day Forecast:** Daily highs, lows, weather icons, and visual temperature range bars.
- **Dynamic Day & Night Sky Gradients:** Full-window gradients that adapt smoothly to each city's weather condition and local day/night cycle.
- **Saved Unit Preference:** Toggle between **°C** and **°F** with automatic persistence via `@AppStorage`.
- **Quick City Switcher:** Horizontally scrollable city pills that automatically include cities you've searched.
- **Custom App Icon:** Full macOS and iOS `AppIcon` asset set included.

## Project Structure

| File | Purpose |
| :--- | :--- |
| `MyApp/MyApp.swift` | SwiftUI `@main` app entry point |
| `MyApp/ContentView.swift` | Main weather dashboard, sky gradient, stats, and 7-day forecast |
| `MyApp/CitySearchView.swift` | Debounced live city search sheet |
| `MyApp/WeatherService.swift` | `URLSession` networking, `Decodable` models, and Open-Meteo API client |
| `MyApp/Assets.xcassets` | Custom multiplatform app icon (`AppIcon`) and color assets |

## Swift & SwiftUI Concepts Used

- Modern Swift concurrency (`async`/`await`, `.task(id:)`, `Task.sleep` debouncing, task cancellation)
- JSON decoding with `Decodable` and `CodingKeys`
- Reactive UI state with `@State`, `@AppStorage`, and `@Environment(\.dismiss)`
- Custom layouts with `GeometryReader`, `LinearGradient`, and `.ultraThinMaterial`
- Multiplatform macOS & iOS support with sandboxed outgoing network access

## Getting Started

1. Clone this repository:
   ```bash
   git clone https://github.com/neavdak/swiftui-weather-app.git
   ```
2. Open `Untitled Project.xcodeproj` in **Xcode**.
3. Select **My Mac** (or an **iOS Simulator**) as the run destination.
4. Press **`⌘R`** to build and run — no API key or extra setup required!

# SimRoutes

A macOS app that simulates realistic car movement on iOS simulators by following actual street routes. Useful for testing location-based features in iOS apps without needing a physical device or going outside.

It fetches real road routes via [OSRM](https://project-osrm.org/) and injects GPS coordinates into the simulator using `xcrun simctl`.

![Swift](https://img.shields.io/badge/Swift-6.0-orange) ![macOS](https://img.shields.io/badge/macOS-15.0+-blue) ![License](https://img.shields.io/badge/license-MIT-green)

![SimRoutes screenshot](screenshot.png)

## Features

- Interactive map — click to place origin (A) and destination (B)
- Real street routing via OSRM (no API key needed)
- Configurable driving speed (km/h)
- Play, pause, resume, stop, restart controls
- Live progress tracking
- Auto-detects booted iOS simulators

## Prerequisites

- **Xcode 16.2+** (includes `xcrun simctl`)
- **macOS 15.0+**
- At least one **iOS Simulator** installed and booted
- **Internet connection** (for OSRM route fetching)

## Getting Started

1. Clone the repository:
   ```bash
   git clone https://github.com/ruimagalhaes/simroutes.git
   cd simroutes
   ```

2. Open the Xcode project:
   ```bash
   open SimRoutes/SimRoutes.xcodeproj
   ```

3. Boot an iOS Simulator from Xcode (Window > Devices and Simulators, or run one from a scheme).

4. Build and run the **SimRoutes** target (macOS).

5. Use the app:
   - Select a booted simulator from the dropdown
   - Click the map to place **point A** (origin)
   - Click again to place **point B** (destination)
   - A route will be fetched automatically
   - Press **Start** to begin the simulation

## How It Works

1. **Route fetching** — The app calls the public [OSRM API](https://router.project-osrm.org/) to get a real road route between two coordinates, returned as a GeoJSON polyline.

2. **Resampling** — The route is resampled into evenly-spaced GPS points using haversine distance calculations, so movement appears smooth at the configured speed.

3. **GPS injection** — Each point is injected into the target iOS Simulator via:
   ```
   xcrun simctl location <udid> set <lat>,<lon>
   ```

4. **Timing** — The interval between injections is calculated from the total route distance and driving speed, producing realistic movement.

## Project Structure

```
simroutes/
└── SimRoutes/
    └── SimRoutes/
        ├── SimRoutesApp.swift          # App entry point
        ├── ContentView.swift           # Root layout
        ├── Models/
        │   ├── Simulator.swift         # Simulator device model
        │   └── SimulationState.swift   # State machine
        ├── ViewModels/
        │   └── SimulationViewModel.swift
        ├── Views/
        │   ├── RouteMapView.swift      # MapKit display
        │   ├── ControlsView.swift      # Playback controls
        │   ├── StatusBarView.swift     # Status & progress
        │   └── SimulatorPickerView.swift
        ├── Services/
        │   ├── OSRMService.swift       # OSRM route API
        │   ├── RouteEngine.swift       # Simulation loop
        │   ├── LocationInjector.swift  # xcrun simctl wrapper
        │   └── SimulatorService.swift  # Simulator discovery
        └── Utilities/
            └── GeoMath.swift           # Haversine & interpolation
```

## License

MIT

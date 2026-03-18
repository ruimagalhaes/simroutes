# SimRoutes

A macOS app that simulates realistic car movement on iOS simulators by following actual street routes. Useful for testing location-based features in iOS apps without needing a physical device or going outside.

It fetches real road routes via [OSRM](https://project-osrm.org/) and injects GPS coordinates into the simulator using `xcrun simctl`.

![Swift](https://img.shields.io/badge/Swift-6.0-orange) ![macOS](https://img.shields.io/badge/macOS-15.0+-blue) ![License](https://img.shields.io/badge/license-MIT-green)

## Features

- Interactive map — click to place origin (A) and destination (B)
- Real street routing via OSRM (no API key needed)
- Configurable driving speed (km/h)
- Play, pause, resume, stop, restart controls
- Live progress tracking
- Auto-detects booted iOS simulators
- Standalone Python CLI alternative included

## Prerequisites

- **Xcode 16.2+** (includes `xcrun simctl`)
- **macOS 15.0+**
- At least one **iOS Simulator** installed and booted
- **Internet connection** (for OSRM route fetching)

For the Python CLI only:
- **Python 3.10+**
- [uv](https://github.com/astral-sh/uv) (optional, for script runner mode)

## Getting Started

### macOS App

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

### Python CLI

A standalone script is included for quick use without Xcode GUI:

```bash
# Basic usage (uses default coordinates in Coimbra, Portugal)
./simulate_drive.py

# Custom speed and step count
./simulate_drive.py --speed 50 --steps 200

# Target a specific simulator
./simulate_drive.py --simulator "iPhone 16 Pro"

# Drive in reverse (B to A)
./simulate_drive.py --reverse
```

**CLI Options:**

| Flag | Default | Description |
|------|---------|-------------|
| `--speed` | `30` | Driving speed in km/h |
| `--steps` | `150` | Number of GPS points to simulate |
| `--simulator` | `iPhone 17 Pro` | Simulator name filter |
| `--reverse` | off | Drive from B to A |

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
├── SimRoutes/
│   └── SimRoutes/
│       ├── SimRoutesApp.swift          # App entry point
│       ├── ContentView.swift           # Root layout
│       ├── Models/
│       │   ├── Simulator.swift         # Simulator device model
│       │   └── SimulationState.swift   # State machine
│       ├── ViewModels/
│       │   └── SimulationViewModel.swift
│       ├── Views/
│       │   ├── RouteMapView.swift      # MapKit display
│       │   ├── ControlsView.swift      # Playback controls
│       │   ├── StatusBarView.swift     # Status & progress
│       │   └── SimulatorPickerView.swift
│       ├── Services/
│       │   ├── OSRMService.swift       # OSRM route API
│       │   ├── RouteEngine.swift       # Simulation loop
│       │   ├── LocationInjector.swift  # xcrun simctl wrapper
│       │   └── SimulatorService.swift  # Simulator discovery
│       └── Utilities/
│           └── GeoMath.swift           # Haversine & interpolation
└── simulate_drive.py                   # Standalone Python CLI
```

## License

MIT

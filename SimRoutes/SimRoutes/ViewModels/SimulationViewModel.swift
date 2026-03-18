import CoreLocation
import Foundation
import MapKit

@MainActor
@Observable
final class SimulationViewModel {
    // Simulator selection
    var availableSimulators: [Simulator] = []
    var selectedSimulator: Simulator?

    // Map state
    var pointA: CLLocationCoordinate2D?
    var pointB: CLLocationCoordinate2D?
    var routeCoordinates: [CLLocationCoordinate2D] = []
    var routeDistance: Double = 0
    var routeDuration: Double = 0

    // Simulation parameters
    var speedKmh: Double = 30.0

    // Journey state
    var state: SimulationState = .idle

    // Engine
    let routeEngine = RouteEngine()

    // MARK: - Actions

    func refreshSimulators() async {
        do {
            availableSimulators = try await SimulatorService.fetchBootedSimulators()
            if selectedSimulator == nil {
                selectedSimulator = availableSimulators.first
            }
            // If current selection is no longer available, reset it
            if let selected = selectedSimulator,
                !availableSimulators.contains(where: { $0.id == selected.id })
            {
                selectedSimulator = availableSimulators.first
            }
        } catch {
            state = .error("Failed to list simulators: \(error.localizedDescription)")
        }
    }

    func handleMapTap(coordinate: CLLocationCoordinate2D) async {
        switch state {
        case .idle:
            pointA = coordinate
            pointB = nil
            routeCoordinates = []
            state = .pointAPlaced
            await injectSingleLocation(coordinate: coordinate)

        case .pointAPlaced:
            pointB = coordinate
            await fetchRoute()

        case .ready, .finished, .error:
            reset()
            pointA = coordinate
            state = .pointAPlaced
            await injectSingleLocation(coordinate: coordinate)

        case .routing, .running, .paused:
            // Ignore taps during these states
            break
        }
    }

    func startSimulation() {
        guard let simulator = selectedSimulator else {
            state = .error("No simulator selected")
            return
        }
        guard state == .ready, !routeCoordinates.isEmpty else { return }

        state = .running
        routeEngine.start(
            points: routeCoordinates,
            speedKmh: speedKmh,
            udid: simulator.id
        ) { [weak self] in
            self?.state = .finished
        }
    }

    func pauseSimulation() {
        guard state == .running else { return }
        routeEngine.pause()
        state = .paused
    }

    func resumeSimulation() {
        guard state == .paused else { return }
        routeEngine.resume()
        state = .running
    }

    func stopSimulation() {
        routeEngine.stop()
        reset()
    }

    func injectSingleLocation(coordinate: CLLocationCoordinate2D) async {
        guard let simulator = selectedSimulator else { return }
        try? await LocationInjector.setLocation(udid: simulator.id, coordinate: coordinate)
    }

    func restartRoute() {
        routeEngine.stop()
        state = .ready
    }

    func reset() {
        routeEngine.stop()
        pointA = nil
        pointB = nil
        routeCoordinates = []
        routeDistance = 0
        routeDuration = 0
        state = .idle
    }

    // MARK: - Computed

    var estimatedTimeString: String {
        guard routeDistance > 0, speedKmh > 0 else { return "" }
        let speedMs = speedKmh * 1000.0 / 3600.0
        let seconds = routeDistance / speedMs
        let minutes = Int(seconds) / 60
        let secs = Int(seconds) % 60
        if minutes > 0 {
            return "\(minutes)m \(secs)s"
        }
        return "\(secs)s"
    }

    var distanceString: String {
        guard routeDistance > 0 else { return "" }
        if routeDistance >= 1000 {
            return String(format: "%.1f km", routeDistance / 1000)
        }
        return String(format: "%.0f m", routeDistance)
    }

    // MARK: - Private

    private func fetchRoute() async {
        guard let a = pointA, let b = pointB else { return }
        state = .routing

        do {
            let route = try await OSRMService.fetchRoute(from: a, to: b)
            routeCoordinates = route.coordinates
            routeDistance = route.distanceMeters
            routeDuration = route.durationSeconds
            state = .ready
        } catch {
            state = .error(error.localizedDescription)
        }
    }
}

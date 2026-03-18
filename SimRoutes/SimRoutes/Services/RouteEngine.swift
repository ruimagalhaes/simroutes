import CoreLocation
import Foundation

@MainActor
@Observable
final class RouteEngine {
    private(set) var currentIndex: Int = 0
    private(set) var totalPoints: Int = 0
    private(set) var progress: Double = 0

    private var simulationTask: Task<Void, Never>?
    private var isPaused: Bool = false

    var isRunning: Bool { simulationTask != nil && !simulationTask!.isCancelled }

    func start(
        points: [CLLocationCoordinate2D],
        speedKmh: Double,
        udid: String,
        onFinished: @escaping () -> Void
    ) {
        let totalDist = GeoMath.totalDistance(points)
        let stepCount = min(max(Int(totalDist / 5.0), 50), 500)
        let resampled = GeoMath.resampleRoute(points, count: stepCount)

        let speedMs = speedKmh * 1000.0 / 3600.0
        let intervalSeconds = (totalDist / Double(stepCount)) / speedMs
        let intervalMs = UInt64(intervalSeconds * 1000)

        self.totalPoints = resampled.count
        self.currentIndex = 0
        self.progress = 0
        self.isPaused = false

        simulationTask = Task { [weak self] in
            for (i, coord) in resampled.enumerated() {
                guard let self, !Task.isCancelled else { break }

                // Pause loop
                while self.isPaused && !Task.isCancelled {
                    try? await Task.sleep(for: .milliseconds(100))
                }
                guard !Task.isCancelled else { break }

                try? await LocationInjector.setLocation(udid: udid, coordinate: coord)

                self.currentIndex = i
                self.progress = resampled.count > 1
                    ? Double(i) / Double(resampled.count - 1)
                    : 1.0

                if i < resampled.count - 1 {
                    try? await Task.sleep(for: .milliseconds(intervalMs))
                }
            }

            if !Task.isCancelled {
                onFinished()
            }
        }
    }

    func pause() {
        isPaused = true
    }

    func resume() {
        isPaused = false
    }

    func stop() {
        simulationTask?.cancel()
        simulationTask = nil
        currentIndex = 0
        totalPoints = 0
        progress = 0
        isPaused = false
    }
}

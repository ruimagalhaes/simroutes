import CoreLocation
import Foundation

enum LocationInjector {
    static func setLocation(
        udid: String,
        coordinate: CLLocationCoordinate2D
    ) async throws {
        _ = try await runProcess(
            executablePath: "/usr/bin/xcrun",
            arguments: [
                "simctl", "location", udid, "set",
                "\(coordinate.latitude),\(coordinate.longitude)",
            ]
        )
    }
}

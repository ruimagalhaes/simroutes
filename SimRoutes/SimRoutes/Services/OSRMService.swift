import CoreLocation
import Foundation

struct OSRMRoute {
    let coordinates: [CLLocationCoordinate2D]
    let distanceMeters: Double
    let durationSeconds: Double
}

enum OSRMService {
    static func fetchRoute(
        from start: CLLocationCoordinate2D,
        to end: CLLocationCoordinate2D
    ) async throws -> OSRMRoute {
        // OSRM uses lon,lat order
        let urlString = "https://router.project-osrm.org/route/v1/driving/"
            + "\(start.longitude),\(start.latitude);\(end.longitude),\(end.latitude)"
            + "?overview=full&geometries=geojson"

        guard let url = URL(string: urlString) else {
            throw OSRMError.invalidURL
        }

        var request = URLRequest(url: url)
        request.setValue("SimRoutes/1.0", forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 10

        let (data, _) = try await URLSession.shared.data(for: request)
        let response = try JSONDecoder().decode(OSRMResponse.self, from: data)

        guard response.code == "Ok", let route = response.routes.first else {
            throw OSRMError.noRoute
        }

        // GeoJSON coordinates are [lon, lat] — flip to CLLocationCoordinate2D
        let coords = route.geometry.coordinates.map { pair in
            CLLocationCoordinate2D(latitude: pair[1], longitude: pair[0])
        }

        return OSRMRoute(
            coordinates: coords,
            distanceMeters: route.distance,
            durationSeconds: route.duration
        )
    }
}

enum OSRMError: LocalizedError {
    case invalidURL
    case noRoute

    var errorDescription: String? {
        switch self {
        case .invalidURL: "Invalid OSRM URL"
        case .noRoute: "Could not find a route between the two points"
        }
    }
}

// MARK: - Decodable models

private struct OSRMResponse: Decodable {
    let code: String
    let routes: [Route]

    struct Route: Decodable {
        let distance: Double
        let duration: Double
        let geometry: Geometry
    }

    struct Geometry: Decodable {
        let coordinates: [[Double]]
    }
}

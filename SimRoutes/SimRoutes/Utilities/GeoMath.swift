import CoreLocation
import Foundation

enum GeoMath {
    private static let earthRadius: Double = 6_371_000 // meters

    static func haversineDistance(
        _ a: CLLocationCoordinate2D,
        _ b: CLLocationCoordinate2D
    ) -> Double {
        let lat1 = a.latitude.radians
        let lon1 = a.longitude.radians
        let lat2 = b.latitude.radians
        let lon2 = b.longitude.radians

        let dlat = lat2 - lat1
        let dlon = lon2 - lon1

        let a2 = sin(dlat / 2) * sin(dlat / 2)
            + cos(lat1) * cos(lat2) * sin(dlon / 2) * sin(dlon / 2)
        return earthRadius * 2 * atan2(sqrt(a2), sqrt(1 - a2))
    }

    static func totalDistance(_ points: [CLLocationCoordinate2D]) -> Double {
        guard points.count > 1 else { return 0 }
        var total: Double = 0
        for i in 1..<points.count {
            total += haversineDistance(points[i - 1], points[i])
        }
        return total
    }

    static func interpolate(
        _ a: CLLocationCoordinate2D,
        _ b: CLLocationCoordinate2D,
        t: Double
    ) -> CLLocationCoordinate2D {
        CLLocationCoordinate2D(
            latitude: a.latitude + t * (b.latitude - a.latitude),
            longitude: a.longitude + t * (b.longitude - a.longitude)
        )
    }

    static func resampleRoute(
        _ points: [CLLocationCoordinate2D],
        count: Int
    ) -> [CLLocationCoordinate2D] {
        guard points.count >= 2, count > 0 else { return points }

        // Build cumulative distance array
        var distances: [Double] = [0.0]
        for i in 1..<points.count {
            let d = haversineDistance(points[i - 1], points[i])
            distances.append(distances.last! + d)
        }

        let total = distances.last!
        guard total > 0 else { return points }

        var resampled: [CLLocationCoordinate2D] = []
        for i in 0...count {
            let targetDist = (Double(i) / Double(count)) * total
            // Find segment containing this distance
            for j in 1..<distances.count {
                if distances[j] >= targetDist {
                    let segLen = distances[j] - distances[j - 1]
                    let t = segLen == 0 ? 0 : (targetDist - distances[j - 1]) / segLen
                    resampled.append(interpolate(points[j - 1], points[j], t: t))
                    break
                }
            }
        }

        return resampled
    }
}

private extension Double {
    var radians: Double { self * .pi / 180 }
}

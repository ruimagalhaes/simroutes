import Foundation

enum SimulationState: Equatable {
    case idle
    case pointAPlaced
    case routing
    case ready
    case running
    case paused
    case finished
    case error(String)

    var statusText: String {
        switch self {
        case .idle: "Click on the map to place point A"
        case .pointAPlaced: "Click on the map to place point B"
        case .routing: "Fetching route..."
        case .ready: "Route ready — press Start"
        case .running: "Simulating..."
        case .paused: "Paused"
        case .finished: "Arrived at destination"
        case .error(let msg): "Error: \(msg)"
        }
    }
}

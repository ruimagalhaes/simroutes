import Foundation

struct Simulator: Identifiable, Hashable {
    let id: String // UDID
    let name: String

    var displayName: String {
        "\(name) (\(id.prefix(8))...)"
    }
}

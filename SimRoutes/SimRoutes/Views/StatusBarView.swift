import SwiftUI

struct StatusBarView: View {
    var viewModel: SimulationViewModel

    var body: some View {
        HStack {
            statusIcon
            Text(statusText)
                .font(.system(.body, design: .monospaced))
            Spacer()
            if viewModel.state == .running || viewModel.state == .paused {
                Text(String(format: "%.0f%%", viewModel.routeEngine.progress * 100))
                    .font(.system(.body, design: .monospaced))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var statusText: String {
        switch viewModel.state {
        case .ready:
            return "\(viewModel.state.statusText) — \(viewModel.distanceString), ~\(viewModel.estimatedTimeString) at \(Int(viewModel.speedKmh)) km/h"
        case .running:
            return "Simulating... \(viewModel.distanceString) at \(Int(viewModel.speedKmh)) km/h"
        case .paused:
            return "Paused — \(viewModel.distanceString) at \(Int(viewModel.speedKmh)) km/h"
        default:
            return viewModel.state.statusText
        }
    }

    @ViewBuilder
    private var statusIcon: some View {
        switch viewModel.state {
        case .idle, .pointAPlaced:
            Image(systemName: "mappin.and.ellipse")
                .foregroundStyle(.secondary)
        case .routing:
            ProgressView()
                .controlSize(.small)
        case .ready:
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
        case .running:
            Image(systemName: "location.fill")
                .foregroundStyle(.blue)
        case .paused:
            Image(systemName: "pause.circle.fill")
                .foregroundStyle(.orange)
        case .finished:
            Image(systemName: "flag.checkered")
                .foregroundStyle(.green)
        case .error:
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.red)
        }
    }
}

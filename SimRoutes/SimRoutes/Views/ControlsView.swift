import SwiftUI

struct ControlsView: View {
    var viewModel: SimulationViewModel

    var body: some View {
        HStack(spacing: 12) {
            Button {
                viewModel.startSimulation()
            } label: {
                Label("Start", systemImage: "play.fill")
            }
            .disabled(viewModel.state != .ready || viewModel.selectedSimulator == nil)

            Button {
                if viewModel.state == .paused {
                    viewModel.resumeSimulation()
                } else {
                    viewModel.pauseSimulation()
                }
            } label: {
                if viewModel.state == .paused {
                    Label("Resume", systemImage: "play.circle")
                } else {
                    Label("Pause", systemImage: "pause.fill")
                }
            }
            .disabled(viewModel.state != .running && viewModel.state != .paused)

            Button {
                viewModel.stopSimulation()
            } label: {
                Label("Stop", systemImage: "stop.fill")
            }
            .disabled(viewModel.state != .running && viewModel.state != .paused)

            Divider()
                .frame(height: 20)

            Button {
                viewModel.restartRoute()
            } label: {
                Label("Restart", systemImage: "arrow.clockwise")
            }
            .disabled(viewModel.state != .running && viewModel.state != .paused && viewModel.state != .finished)

            Button {
                viewModel.reset()
            } label: {
                Label("Reset", systemImage: "arrow.counterclockwise")
            }
            .disabled(viewModel.state == .running || viewModel.state == .idle)
        }
        .controlSize(.large)
    }
}

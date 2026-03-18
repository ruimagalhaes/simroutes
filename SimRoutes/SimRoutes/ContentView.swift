import SwiftUI

struct ContentView: View {
    @State private var viewModel = SimulationViewModel()

    var body: some View {
        VStack(spacing: 0) {
            // Top toolbar
            HStack {
                SimulatorPickerView(
                    simulators: viewModel.availableSimulators,
                    selection: $viewModel.selectedSimulator
                ) {
                    Task { await viewModel.refreshSimulators() }
                }

                Spacer()

                HStack(spacing: 4) {
                    Text("Speed:")
                    TextField("km/h", value: $viewModel.speedKmh, format: .number)
                        .frame(width: 60)
                        .textFieldStyle(.roundedBorder)
                    Text("km/h")
                        .foregroundStyle(.secondary)
                }
            }
            .padding()

            Divider()

            // Map
            RouteMapView(viewModel: viewModel)

            Divider()

            // Bottom bar
            VStack(spacing: 8) {
                StatusBarView(viewModel: viewModel)
                ControlsView(viewModel: viewModel)
            }
            .padding()
        }
        .frame(minWidth: 700, minHeight: 500)
        .task {
            await viewModel.refreshSimulators()
        }
    }
}

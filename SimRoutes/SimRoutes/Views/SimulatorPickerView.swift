import SwiftUI

struct SimulatorPickerView: View {
    let simulators: [Simulator]
    @Binding var selection: Simulator?
    var onRefresh: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Picker("Simulator", selection: $selection) {
                Text("No Simulator").tag(Optional<Simulator>.none)
                ForEach(simulators) { sim in
                    Text(sim.displayName).tag(Optional(sim))
                }
            }
            .frame(maxWidth: 300)

            Button(action: onRefresh) {
                Image(systemName: "arrow.clockwise")
            }
            .help("Refresh simulator list")
        }
    }
}

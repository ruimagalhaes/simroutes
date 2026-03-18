import Foundation

enum SimulatorService {
    static func fetchBootedSimulators() async throws -> [Simulator] {
        let (stdout, _) = try await runProcess(
            executablePath: "/usr/bin/xcrun",
            arguments: ["simctl", "list", "devices", "--json"]
        )

        let data = Data(stdout.utf8)
        let decoded = try JSONDecoder().decode(DeviceListResponse.self, from: data)

        var simulators: [Simulator] = []
        for (_, devices) in decoded.devices {
            for device in devices where device.state == "Booted" {
                simulators.append(Simulator(id: device.udid, name: device.name))
            }
        }

        return simulators.sorted { $0.name < $1.name }
    }
}

// MARK: - JSON Models

private struct DeviceListResponse: Decodable {
    let devices: [String: [DeviceInfo]]
}

private struct DeviceInfo: Decodable {
    let name: String
    let udid: String
    let state: String
    let isAvailable: Bool
}

// MARK: - Process helper

func runProcess(
    executablePath: String,
    arguments: [String]
) async throws -> (stdout: String, stderr: String) {
    try await withCheckedThrowingContinuation { continuation in
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executablePath)
        process.arguments = arguments

        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe

        process.terminationHandler = { _ in
            let stdoutData = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
            let stderrData = stderrPipe.fileHandleForReading.readDataToEndOfFile()
            let stdout = String(data: stdoutData, encoding: .utf8) ?? ""
            let stderr = String(data: stderrData, encoding: .utf8) ?? ""
            continuation.resume(returning: (stdout, stderr))
        }

        do {
            try process.run()
        } catch {
            continuation.resume(throwing: error)
        }
    }
}

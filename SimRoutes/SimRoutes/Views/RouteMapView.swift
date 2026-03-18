import MapKit
import SwiftUI

struct RouteMapView: View {
    var viewModel: SimulationViewModel
    @State private var cameraPosition: MapCameraPosition = .region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 40.21, longitude: -8.41),
            span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
        )
    )

    var body: some View {
        MapReader { proxy in
            Map(position: $cameraPosition) {
                if let a = viewModel.pointA {
                    Annotation("A", coordinate: a) {
                        PointMarker(letter: "A", color: .green)
                    }
                }

                if let b = viewModel.pointB {
                    Annotation("B", coordinate: b) {
                        PointMarker(letter: "B", color: .red)
                    }
                }

                if !viewModel.routeCoordinates.isEmpty {
                    MapPolyline(coordinates: viewModel.routeCoordinates)
                        .stroke(.blue, lineWidth: 4)
                }
            }
            .mapStyle(.standard)
            .onTapGesture { screenPosition in
                if let coordinate = proxy.convert(screenPosition, from: .local) {
                    Task {
                        await viewModel.handleMapTap(coordinate: coordinate)
                        fitMapToContent()
                    }
                }
            }
        }
    }

    private func fitMapToContent() {
        var allPoints: [CLLocationCoordinate2D] = []
        if let a = viewModel.pointA { allPoints.append(a) }
        if let b = viewModel.pointB { allPoints.append(b) }

        guard allPoints.count >= 2 else { return }

        let lats = allPoints.map(\.latitude)
        let lons = allPoints.map(\.longitude)
        let center = CLLocationCoordinate2D(
            latitude: (lats.min()! + lats.max()!) / 2,
            longitude: (lons.min()! + lons.max()!) / 2
        )
        let span = MKCoordinateSpan(
            latitudeDelta: (lats.max()! - lats.min()!) * 1.5 + 0.005,
            longitudeDelta: (lons.max()! - lons.min()!) * 1.5 + 0.005
        )
        withAnimation {
            cameraPosition = .region(MKCoordinateRegion(center: center, span: span))
        }
    }
}

private struct PointMarker: View {
    let letter: String
    let color: Color

    var body: some View {
        ZStack {
            Circle()
                .fill(color)
                .frame(width: 28, height: 28)
            Circle()
                .strokeBorder(.white, lineWidth: 2)
                .frame(width: 28, height: 28)
            Text(letter)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
        }
    }
}

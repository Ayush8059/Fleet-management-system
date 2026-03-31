import SwiftUI
import MapKit
import CoreLocation

// MARK: - UIKit Map Wrapper (renders polyline overlays)

struct DriverRouteMapView: UIViewRepresentable {
    @Binding var route: MKRoute?
    @Binding var userTrackingMode: MKUserTrackingMode
    var startCoordinate: CLLocationCoordinate2D?
    var endCoordinate: CLLocationCoordinate2D?

    func makeUIView(context: Context) -> MKMapView {
        let map = MKMapView()
        map.delegate = context.coordinator
        map.showsUserLocation = true
        map.userTrackingMode = .followWithHeading
        map.showsCompass = true
        map.showsScale = true
        map.mapType = .mutedStandard
        map.pointOfInterestFilter = .includingAll
        return map
    }

    func updateUIView(_ mapView: MKMapView, context: Context) {
        // Remove old overlays & annotations
        mapView.removeOverlays(mapView.overlays)
        mapView.removeAnnotations(mapView.annotations.filter { !($0 is MKUserLocation) })

        mapView.userTrackingMode = userTrackingMode

        guard let route = route else { return }

        // Draw polyline
        mapView.addOverlay(route.polyline, level: .aboveRoads)

        // Add start/end markers
        if let start = startCoordinate {
            let pin = MKPointAnnotation()
            pin.coordinate = start
            pin.title = "Start"
            mapView.addAnnotation(pin)
        }
        if let end = endCoordinate {
            let pin = MKPointAnnotation()
            pin.coordinate = end
            pin.title = "Destination"
            mapView.addAnnotation(pin)
        }

        // Zoom to fit route
        let rect = route.polyline.boundingMapRect
        let insets = UIEdgeInsets(top: 100, left: 60, bottom: 340, right: 60)
        mapView.setVisibleMapRect(rect, edgePadding: insets, animated: true)
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    class Coordinator: NSObject, MKMapViewDelegate {
        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            if let polyline = overlay as? MKPolyline {
                let renderer = MKPolylineRenderer(polyline: polyline)
                renderer.strokeColor = UIColor.systemCyan
                renderer.lineWidth = 6
                renderer.lineCap = .round
                return renderer
            }
            return MKOverlayRenderer(overlay: overlay)
        }

        func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
            guard !(annotation is MKUserLocation) else { return nil }

            let id = "TripPin"
            let view = mapView.dequeueReusableAnnotationView(withIdentifier: id) as? MKMarkerAnnotationView
                ?? MKMarkerAnnotationView(annotation: annotation, reuseIdentifier: id)

            view.annotation = annotation
            if annotation.title == "Start" {
                view.markerTintColor = .systemCyan
                view.glyphImage = UIImage(systemName: "flag.fill")
            } else {
                view.markerTintColor = .systemRed
                view.glyphImage = UIImage(systemName: "mappin")
            }
            return view
        }
    }
}

// MARK: - Full-Screen Driver Navigation View

struct DriverNavigationView: View {
    @ObservedObject var tripViewModel: TripViewModel
    @StateObject private var locationManager = LocationManager.shared
    @Environment(\.dismiss) private var dismiss

    // Route state
    @State private var activeTrip: Trip?
    @State private var route: MKRoute?
    @State private var isCalculatingRoute = false
    @State private var startCoord: CLLocationCoordinate2D?
    @State private var endCoord: CLLocationCoordinate2D?
    @State private var trackingMode: MKUserTrackingMode = .followWithHeading

    // Turn-by-turn
    @State private var routeSteps: [MKRoute.Step] = []
    @State private var currentStepIndex: Int = 0

    // Geofence
    @State private var showGeofenceAlert = false
    @State private var showEndTripAlert = false
    @State private var tripJustCompleted = false

    var body: some View {
        ZStack {
            // 1. Map with route polyline
            DriverRouteMapView(
                route: $route,
                userTrackingMode: $trackingMode,
                startCoordinate: startCoord,
                endCoordinate: endCoord
            )
            .ignoresSafeArea()

            // 2. Top bar
            VStack {
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "chevron.left")
                            .font(.title2.bold())
                            .foregroundColor(.primary)
                            .padding(12)
                            .background(.ultraThinMaterial)
                            .clipShape(Circle())
                    }
                    Spacer()

                    // Recenter button
                    Button(action: {
                        trackingMode = .followWithHeading
                    }) {
                        Image(systemName: "location.fill")
                            .font(.title3)
                            .foregroundColor(.cyan)
                            .padding(12)
                            .background(.ultraThinMaterial)
                            .clipShape(Circle())
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)

                // Turn instruction banner
                if !routeSteps.isEmpty && currentStepIndex < routeSteps.count {
                    let step = routeSteps[currentStepIndex]
                    HStack(spacing: 12) {
                        Image(systemName: turnIcon(for: step.instructions))
                            .font(.title2.bold())
                            .foregroundColor(.white)
                            .frame(width: 44, height: 44)
                            .background(Color.cyan)
                            .clipShape(RoundedRectangle(cornerRadius: 12))

                        VStack(alignment: .leading, spacing: 2) {
                            Text(step.instructions.isEmpty ? "Continue on route" : step.instructions)
                                .font(.subheadline.bold())
                                .lineLimit(2)
                            Text(String(format: "%.0f m", step.distance))
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()

                        // Step counter
                        Text("\(currentStepIndex + 1)/\(routeSteps.count)")
                            .font(.caption2.bold())
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(.cyan.opacity(0.15))
                            .foregroundColor(.cyan)
                            .clipShape(Capsule())
                    }
                    .padding(14)
                    .background(.ultraThinMaterial)
                    .cornerRadius(16)
                    .shadow(color: .black.opacity(0.08), radius: 10, y: 4)
                    .padding(.horizontal, 16)
                    .onTapGesture {
                        // Advance to next step on tap
                        if currentStepIndex < routeSteps.count - 1 {
                            currentStepIndex += 1
                        }
                    }
                }

                Spacer()
            }

            // 3. Bottom panel
            VStack {
                Spacer()
                bottomPanel
            }
        }
        .navigationBarHidden(true)
        .navigationBarBackButtonHidden(true)
        .onAppear {
            locationManager.startTracking()
            findActiveTripAndCalculateRoute()
        }
        .onDisappear {
            locationManager.stopTracking()
            locationManager.stopMonitoring()
        }
        .alert("You've arrived!", isPresented: $showGeofenceAlert) {
            Button("Complete Trip") {
                updateTripStatus(to: "Completed")
            }
            Button("Continue", role: .cancel) {}
        } message: {
            Text("You are within 200m of your destination. Would you like to mark this trip as completed?")
        }
        .alert("End Trip", isPresented: $showEndTripAlert) {
            Button("Cancel", role: .cancel) {}
            Button("End Trip", role: .destructive) {
                updateTripStatus(to: "Completed")
            }
        } message: {
            Text("Are you sure you want to end this trip?")
        }
    }

    // MARK: - Bottom Panel

    @ViewBuilder
    private var bottomPanel: some View {
        if tripJustCompleted {
            // Completed state
            VStack(spacing: 16) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 48))
                    .foregroundColor(.green)

                Text("Trip Completed!")
                    .font(.title2.bold())

                Button("Back to Dashboard") {
                    dismiss()
                }
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.cyan)
                .foregroundColor(.white)
                .cornerRadius(16)
            }
            .padding(24)
            .background(.ultraThinMaterial)
            .cornerRadius(28)
            .shadow(color: .black.opacity(0.12), radius: 20, y: -5)
            .padding(.horizontal, 16)
            .padding(.bottom, 40)

        } else if let trip = activeTrip {
            VStack(spacing: 16) {
                // Drag handle
                Capsule()
                    .fill(Color.gray.opacity(0.3))
                    .frame(width: 40, height: 5)

                // Route info
                HStack(alignment: .top, spacing: 14) {
                    // Status indicator
                    VStack(spacing: 4) {
                        Circle()
                            .fill(Color.cyan)
                            .frame(width: 12, height: 12)
                        Rectangle()
                            .fill(Color.gray.opacity(0.3))
                            .frame(width: 2, height: 30)
                        Circle()
                            .fill(Color.red)
                            .frame(width: 12, height: 12)
                    }
                    .padding(.top, 4)

                    VStack(alignment: .leading, spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("FROM")
                                .font(.caption2.bold())
                                .foregroundColor(.secondary)
                            Text(trip.startLocation)
                                .font(.subheadline.bold())
                                .lineLimit(1)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("TO")
                                .font(.caption2.bold())
                                .foregroundColor(.secondary)
                            Text(trip.endLocation)
                                .font(.subheadline.bold())
                                .lineLimit(1)
                        }
                    }

                    Spacer()

                    // Distance & ETA
                    if isCalculatingRoute {
                        ProgressView()
                    } else if let route = route {
                        VStack(alignment: .trailing, spacing: 4) {
                            Text(String(format: "%.1f km", route.distance / 1000))
                                .font(.headline)
                                .foregroundColor(.cyan)
                            Text("\(Int(route.expectedTravelTime / 60)) min")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }

                Divider()

                // Status badge
                HStack {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(trip.status == "Started" ? Color.green : Color.orange)
                            .frame(width: 8, height: 8)
                        Text(trip.status == "Started" ? "Trip Active" : "Ready to Start")
                            .font(.caption.bold())
                            .foregroundColor(trip.status == "Started" ? .green : .orange)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background((trip.status == "Started" ? Color.green : Color.orange).opacity(0.1))
                    .clipShape(Capsule())

                    Spacer()

                    Text(trip.vehicleType.rawValue)
                        .font(.caption.bold())
                        .foregroundColor(.cyan)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(.cyan.opacity(0.1))
                        .clipShape(Capsule())
                }

                // Action button
                if trip.status == "Accepted" || trip.status == "Pending" {
                    Button(action: {
                        updateTripStatus(to: "Started")
                    }) {
                        HStack {
                            Image(systemName: "play.fill")
                            Text("Start Trip")
                        }
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.cyan)
                        .foregroundColor(.white)
                        .cornerRadius(16)
                    }
                } else if trip.status == "Started" {
                    Button(action: {
                        showEndTripAlert = true
                    }) {
                        HStack {
                            Image(systemName: "flag.checkered")
                            Text("End Trip")
                        }
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.green)
                        .foregroundColor(.white)
                        .cornerRadius(16)
                    }
                }
            }
            .padding(20)
            .background(.ultraThinMaterial)
            .cornerRadius(28)
            .shadow(color: .black.opacity(0.12), radius: 20, y: -5)
            .padding(.horizontal, 16)
            .padding(.bottom, 40)

        } else {
            // No trip state
            VStack(spacing: 12) {
                Image(systemName: "car.side")
                    .font(.largeTitle)
                    .foregroundColor(.secondary)
                Text("No Active Trips")
                    .font(.headline)
                    .foregroundColor(.secondary)
                Text("Accept a trip to begin navigation")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(30)
            .frame(maxWidth: .infinity)
            .background(.ultraThinMaterial)
            .cornerRadius(28)
            .shadow(color: .black.opacity(0.1), radius: 15, y: -5)
            .padding(.horizontal, 16)
            .padding(.bottom, 40)
        }
    }

    // MARK: - Logic

    private func findActiveTripAndCalculateRoute() {
        // Priority: Started > Accepted > Pending
        if let started = tripViewModel.trips.first(where: { $0.status == "Started" }) {
            self.activeTrip = started
        } else if let accepted = tripViewModel.trips.first(where: { $0.status == "Accepted" }) {
            self.activeTrip = accepted
        } else if let pending = tripViewModel.trips.first(where: { $0.status == "Pending" }) {
            self.activeTrip = pending
        }

        guard let trip = activeTrip else { return }

        isCalculatingRoute = true
        let geocoder = CLGeocoder()

        geocoder.geocodeAddressString(trip.startLocation) { startPlacemarks, _ in
            guard let startLoc = startPlacemarks?.first?.location else {
                self.isCalculatingRoute = false
                return
            }
            self.startCoord = startLoc.coordinate

            geocoder.geocodeAddressString(trip.endLocation) { endPlacemarks, _ in
                guard let endLoc = endPlacemarks?.first?.location else {
                    self.isCalculatingRoute = false
                    return
                }
                self.endCoord = endLoc.coordinate
                self.calculateDirections(from: startLoc.coordinate, to: endLoc.coordinate)
            }
        }
    }

    private func calculateDirections(from start: CLLocationCoordinate2D, to end: CLLocationCoordinate2D) {
        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: MKPlacemark(coordinate: start))
        request.destination = MKMapItem(placemark: MKPlacemark(coordinate: end))
        request.transportType = .automobile

        MKDirections(request: request).calculate { response, error in
            isCalculatingRoute = false
            guard let route = response?.routes.first else {
                print("❌ Route calculation failed: \(error?.localizedDescription ?? "unknown")")
                return
            }
            self.route = route
            self.routeSteps = route.steps.filter { !$0.instructions.isEmpty }
            self.currentStepIndex = 0

            // Start geofence if trip is already started
            if activeTrip?.status == "Started" {
                locationManager.startMonitoringDestination(coordinate: end)
                locationManager.onGeofenceEntered = {
                    DispatchQueue.main.async {
                        self.showGeofenceAlert = true
                    }
                }
            }
        }
    }

    private func updateTripStatus(to newStatus: String) {
        guard let trip = activeTrip else { return }

        tripViewModel.updateTripStatus(tripID: trip.id.uuidString, newStatus: newStatus)

        DispatchQueue.main.async {
            self.activeTrip?.status = newStatus

            if newStatus == "Started" {
                // Begin geofence monitoring
                if let endCoord = self.endCoord {
                    locationManager.startMonitoringDestination(coordinate: endCoord)
                    locationManager.onGeofenceEntered = {
                        DispatchQueue.main.async {
                            self.showGeofenceAlert = true
                        }
                    }
                }
            } else if newStatus == "Completed" {
                locationManager.stopMonitoring()
                locationManager.stopTracking()
                self.tripJustCompleted = true
                self.activeTrip = nil
            }
        }
    }

    // MARK: - Helpers

    private func turnIcon(for instruction: String) -> String {
        let lower = instruction.lowercased()
        if lower.contains("left") { return "arrow.turn.up.left" }
        if lower.contains("right") { return "arrow.turn.up.right" }
        if lower.contains("u-turn") { return "arrow.uturn.down" }
        if lower.contains("merge") { return "arrow.merge" }
        if lower.contains("exit") { return "arrow.up.right" }
        if lower.contains("destination") { return "mappin.circle.fill" }
        return "arrow.up"
    }
}

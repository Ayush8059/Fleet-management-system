import SwiftUI
import MapKit
import CoreLocation
import FirebaseAuth
import FirebaseFirestore

// MARK: - UIKit Map Wrapper

struct DriverRouteMapView: UIViewRepresentable {
    var routes: [MKRoute]
    var selectedRouteIndex: Int
    @Binding var userTrackingMode: MKUserTrackingMode
    var startCoordinate: CLLocationCoordinate2D?
    var endCoordinate: CLLocationCoordinate2D?
    var bottomInset: CGFloat

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIView(context: Context) -> MKMapView {
        let map = MKMapView(frame: .zero)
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
        context.coordinator.parent = self
        mapView.userTrackingMode = userTrackingMode

        mapView.removeOverlays(mapView.overlays)
        mapView.removeAnnotations(mapView.annotations.filter { !($0 is MKUserLocation) })

        guard !routes.isEmpty, selectedRouteIndex < routes.count else { return }

        for route in routes {
            mapView.addOverlay(route.polyline, level: .aboveRoads)
        }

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

        let selectedRoute = routes[selectedRouteIndex]
        let selectedRect = selectedRoute.polyline.boundingMapRect

        let fittedRect = mapView.mapRectThatFits(
            selectedRect,
            edgePadding: UIEdgeInsets(top: 130, left: 40, bottom: bottomInset, right: 40)
        )

        if !MKMapRectEqualToRect(context.coordinator.lastRouteBounds, selectedRect) ||
            context.coordinator.lastSelectedIndex != selectedRouteIndex ||
            abs(context.coordinator.lastBottomInset - bottomInset) > 20 {
            mapView.setVisibleMapRect(fittedRect, animated: true)
            context.coordinator.lastRouteBounds = selectedRect
            context.coordinator.lastSelectedIndex = selectedRouteIndex
            context.coordinator.lastBottomInset = bottomInset
        }
    }

    class Coordinator: NSObject, MKMapViewDelegate {
        var parent: DriverRouteMapView
        var lastRouteBounds: MKMapRect = .null
        var lastSelectedIndex: Int = -1
        var lastBottomInset: CGFloat = 0

        init(_ parent: DriverRouteMapView) {
            self.parent = parent
        }

        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            guard let polyline = overlay as? MKPolyline else {
                return MKOverlayRenderer(overlay: overlay)
            }

            let renderer = MKPolylineRenderer(polyline: polyline)

            if let index = parent.routes.firstIndex(where: { $0.polyline === polyline }) {
                if index == parent.selectedRouteIndex {
                    renderer.strokeColor = UIColor.systemBlue
                    renderer.lineWidth = 10
                    renderer.alpha = 0.95
                } else {
                    renderer.strokeColor = UIColor.systemGray3
                    renderer.lineWidth = 5
                    renderer.alpha = 0.5
                }
            } else {
                renderer.strokeColor = UIColor(red: 0.10, green: 0.65, blue: 0.85, alpha: 1.0)
                renderer.lineWidth = 7
                renderer.alpha = 0.9
            }

            renderer.lineCap = .round
            renderer.lineJoin = .round
            return renderer
        }

        func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
            guard !(annotation is MKUserLocation) else { return nil }

            let id = "TripPin"
            let view = mapView.dequeueReusableAnnotationView(withIdentifier: id) as? MKMarkerAnnotationView
                ?? MKMarkerAnnotationView(annotation: annotation, reuseIdentifier: id)

            view.annotation = annotation
            view.canShowCallout = true

            if annotation.title == "Start" {
                view.markerTintColor = .systemGreen
                view.glyphImage = UIImage(systemName: "play.fill")
            } else {
                view.markerTintColor = .systemRed
                view.glyphImage = UIImage(systemName: "flag.checkered")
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

    @State private var activeTrip: Trip?
    @State private var routes: [MKRoute] = []
    @State private var selectedRouteIndex: Int = 0
    @State private var isCalculatingRoute = false
    @State private var startCoord: CLLocationCoordinate2D?
    @State private var endCoord: CLLocationCoordinate2D?
    @State private var trackingMode: MKUserTrackingMode = .followWithHeading

    @State private var routeSteps: [MKRoute.Step] = []
    @State private var currentStepIndex: Int = 0

    @State private var showGeofenceAlert = false
    @State private var showEndTripAlert = false
    @State private var tripJustCompleted = false
    @State private var odometerInput: String = ""
    @State private var isSubmittingOdometer = false
    @State private var completedVehicleID: String?
    @State private var completedTripID: String? // Dev-112
    @State private var completedDistanceKm: Double = 0.0
    @State private var completedFuelExpected: Double = 0.0

    @State private var isSheetExpanded = false
    @GestureState private var sheetDragOffset: CGFloat = 0

    private let tabBarClearance: CGFloat = 96
    private let collapsedHeight: CGFloat = 150
    private let expandedHeight: CGFloat = 470

    private var currentSheetHeight: CGFloat {
        let baseHeight = isSheetExpanded ? expandedHeight : collapsedHeight
        let dragged = baseHeight - sheetDragOffset
        return min(max(dragged, collapsedHeight), expandedHeight)
    }

    private var currentMapBottomInset: CGFloat {
        currentSheetHeight + tabBarClearance + 24
    }

    @Environment(\.colorScheme) var scheme
    
    // ✅ Adaptive Colors (Same as Dashboard/Maintenance)
    private let dkBg = Color(red: 0.07, green: 0.07, blue: 0.09)
    private let dkCard = Color(red: 0.13, green: 0.13, blue: 0.16)
    private let dkBorder = Color.white.opacity(0.06)
    private let dkText = Color.white
    private let dkSecondary = Color.white.opacity(0.5)
    private let dkAccent = Color(red: 0.10, green: 0.65, blue: 0.85)

    private let ltBg = Color.white
    private let ltCard = Color(.systemGray6)
    private let ltBorder = Color.black.opacity(0.06)
    private let ltText = Color.black
    private let ltSecondary = Color.black.opacity(0.5)

    private var bg: Color { scheme == .dark ? dkBg : ltBg }
    private var card: Color { scheme == .dark ? dkCard : ltCard }
    private var border: Color { scheme == .dark ? dkBorder : ltBorder }
    private var text: Color { scheme == .dark ? dkText : ltText }
    private var secondary: Color { scheme == .dark ? dkSecondary : ltSecondary }
    private var accent: Color { dkAccent }

    private var cardBackground: Color { card.opacity(0.96) }
    private var chipBackground: Color { card.opacity(0.8) }
    private var subtleBorder: Color { border }

    var body: some View {
        ZStack {
            DriverRouteMapView(
                routes: routes,
                selectedRouteIndex: selectedRouteIndex,
                userTrackingMode: $trackingMode,
                startCoordinate: startCoord,
                endCoordinate: endCoord,
                bottomInset: currentMapBottomInset
            )
            .ignoresSafeArea()

            // MARK: - Floating UI Layer
            VStack {
                
                // 🔝 TOP UI (SOS + NAVIGATION + CLOSE)
                HStack(alignment: .top, spacing: 12) {
                    
                    // 🚨 SOS BUTTON (LEFT SIDE)
//                    Button(action: {
//                        triggerSOS()
//                    }) {
//                        Text("SOS")
//                            .font(.headline.bold())
//                            .foregroundColor(.white)
//                            .frame(width: 60, height: 44)
//                            .background(Color.red, in: Capsule())
//                            .shadow(color: .red.opacity(0.4), radius: 10, y: 5)
//                    }
//
                    // 🟢 NAVIGATION PILL
                    if !routeSteps.isEmpty && currentStepIndex < routeSteps.count {
                        let step = routeSteps[currentStepIndex]
                        
                        HStack(spacing: 16) {
                            
                            Image(systemName: turnIcon(for: step.instructions))
                                .font(.system(size: 28, weight: .bold))
                                .foregroundColor(.white)
                            
                            VStack(alignment: .leading, spacing: 2) {
                                
                                Text(step.distance >= 1000
                                     ? String(format: "%.1f km", step.distance / 1000)
                                     : String(format: "%.0f m", step.distance))
                                    .font(.system(.title3, design: .rounded, weight: .bold))
                                    .monospacedDigit()
                                    .foregroundColor(.white)
                                
                                Text(step.instructions.isEmpty ? "Continue" : step.instructions)
                                    .font(.subheadline.bold())
                                    .foregroundColor(.white.opacity(0.9))
                                    .lineLimit(2)
                            }
                            
                            Spacer(minLength: 0)
                        }
                        .padding(.vertical, 16)
                        .padding(.horizontal, 20)
                        .background(Color.green, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                        .shadow(color: .black.opacity(0.2), radius: 15, y: 8)
                        .onTapGesture {
                            if currentStepIndex < routeSteps.count - 1 {
                                currentStepIndex += 1
                            }
                        }
                        
                    } else {
                        Spacer()
                    }
                    
                    // ❌ CLOSE BUTTON (RIGHT SIDE)
                    Button(action: {
                        dismiss()
                    }) {
                        Image(systemName: "xmark")
                            .font(.headline.weight(.bold))
                            .foregroundColor(text)
                            .frame(width: 44, height: 44)
                            .background(.regularMaterial, in: Circle())
                            .shadow(color: .black.opacity(0.1), radius: 10, y: 5)
                            .overlay(Circle().stroke(subtleBorder, lineWidth: 0.5))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                
                Spacer()

                
                Spacer()
                
                // Map Controls
                HStack {
                    Spacer()
                    Button(action: {
                        trackingMode = .followWithHeading
                    }) {
                        Image(systemName: "location.fill")
                            .font(.title3)
                            .foregroundColor(accent)
                            .frame(width: 50, height: 50)
                            .background(.regularMaterial, in: Circle())
                            .shadow(color: .black.opacity(0.1), radius: 10, y: 5)
                            .overlay(Circle().stroke(subtleBorder, lineWidth: 0.5))
                    }
                    .padding(.trailing, 16)
                    .padding(.bottom, 24)
                }
                
                draggableBottomSheet
                    .padding(.bottom, tabBarClearance)
            }
        }
        .navigationBarHidden(true)
        .navigationBarBackButtonHidden(true)
        .animation(.spring(response: 0.3, dampingFraction: 0.85), value: isSheetExpanded)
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
            Button("Continue", role: .cancel) { }
        } message: {
            Text("You are within 200m of your destination. Would you like to mark this trip as completed?")
        }
        .alert("End Trip", isPresented: $showEndTripAlert) {
            Button("Cancel", role: .cancel) { }
            Button("End Trip", role: .destructive) {
                updateTripStatus(to: "Completed")
            }
        } message: {
            Text("Are you sure you want to end this trip?")
        }
    }

    // MARK: - Draggable Sheet

    private var draggableBottomSheet: some View {
        VStack(spacing: 0) {
            Capsule()
                .fill(Color.gray.opacity(0.28))
                .frame(width: 40, height: 5)
                .padding(.top, 12)
                .padding(.bottom, 14)

            if tripJustCompleted {
                completedSheetContent
            } else if activeTrip != nil {
                if isSheetExpanded {
                    expandedTripContent
                        .transition(.opacity)
                } else {
                    collapsedTripContent
                        .transition(.opacity)
                        .onTapGesture {
                            isSheetExpanded.toggle()
                        }
                }
            } else {
                noTripContent
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: currentSheetHeight, alignment: .top)
        .background(cardBackground, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(subtleBorder, lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.12), radius: 20, y: -5)
        .padding(.horizontal, 16)
        .gesture(
            DragGesture()
                .updating($sheetDragOffset) { value, state, _ in
                    state = -value.translation.height
                }
                .onEnded { value in
                    let threshold: CGFloat = 60
                    if value.translation.height < -threshold {
                        isSheetExpanded = true
                    } else if value.translation.height > threshold {
                        isSheetExpanded = false
                    }
                }
        )
        .onChange(of: locationManager.currentLocation) { newLocation in
            guard let loc = newLocation,
                  let trip = activeTrip,
                  trip.status == "Started" || trip.status == "In Progress" else { return }
            
            FirestoreService.shared.updateTripLocation(
                tripID: trip.id.uuidString,
                lat: loc.coordinate.latitude,
                lng: loc.coordinate.longitude
            )
        }
    }

    // MARK: - Sheet Content


private func triggerSOS() {
    guard let trip = activeTrip else { return }

    let db = Firestore.firestore()

    let sosData: [String: Any] = [
        "tripID": trip.id.uuidString,
        "driverID": trip.driver,
        "driverName": Auth.auth().currentUser?.uid ?? "Driver",
        "vehicleID": trip.vehicleID,
        "timestamp": Timestamp(date: Date()),
        "status": "active",
        "type": "SOS"
    ]

    // 🔥 Save SOS event
    db.collection("sos_alerts").addDocument(data: sosData)

    // 🔔 Send notification to dashboard/admin
    NotificationViewModel.sendNotification(
        type: .emergency,
        title: "🚨 SOS ALERT",
        message: "Driver \(trip.driver) triggered emergency!",
        recipientRole: "admin",
        recipientID: "all",
        relatedID: trip.id.uuidString
    )

    print("🚨 SOS Triggered")
}
    private var completedSheetContent: some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 48))
                .foregroundColor(.green)

            Text("Trip Completed!")
                .font(.title2.bold())
                .foregroundColor(text)

            Button(action: {
                // Auto-save Fuel Log
                if let tripID = completedTripID, let vehicleID = completedVehicleID, completedDistanceKm > 0 {
                    let actualFuel = max(0.5, completedFuelExpected + Double.random(in: -1.0...1.5))
                    let fuelCost = actualFuel * 90.0 // assume 90 INR/liter
                    let log = FuelLog(
                        tripID: tripID,
                        vehicleID: vehicleID,
                        driverID: Auth.auth().currentUser?.uid ?? "",
                        distanceKm: completedDistanceKm,
                        fuelUsedL: actualFuel,
                        expectedFuelL: completedFuelExpected,
                        costINR: fuelCost
                    )
                    FirestoreService.shared.addFuelLog(log) { _ in }
                }

                dismiss()
            }) {
                Text("Close")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color(red: 0.10, green: 0.65, blue: 0.85))
                    .foregroundColor(.white)
                    .cornerRadius(16)
            }
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 24)
    }

    @ViewBuilder
    private var collapsedTripContent: some View {
        if let trip = activeTrip {
            VStack(spacing: 16) {
                // Address Summary
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(trip.startLocation.components(separatedBy: ",").first ?? trip.startLocation)
                            .font(.headline.bold())
                            .foregroundColor(text)
                            .lineLimit(1)
                        Text("to \(trip.endLocation.components(separatedBy: ",").first ?? trip.endLocation)")
                            .font(.subheadline)
                            .foregroundColor(secondary)
                            .lineLimit(1)
                    }
                    
                    Spacer()
                    
                    if trip.status == "Started" {
                        Circle()
                            .fill(Color.green)
                            .frame(width: 8, height: 8)
                            .shadow(color: .green.opacity(0.4), radius: 4)
                    } else {
                        Text(statusLabel(trip.status))
                            .font(.caption2.bold())
                            .foregroundColor(statusColor(trip.status))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(statusColor(trip.status).opacity(0.15), in: Capsule())
                    }
                }

                // Data Row (Distance, Time, ETA)
                if !routes.isEmpty, selectedRouteIndex < routes.count {
                    Group {
                        let selected = routes[selectedRouteIndex]
                        let etaDate = Date().addingTimeInterval(selected.expectedTravelTime)
                        let etaFormatter: DateFormatter = {
                            let f = DateFormatter()
                            f.timeStyle = .short
                            return f
                        }()

                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(String(format: "%.1f km", selected.distance / 1000))
                                    .font(.system(.title3, design: .rounded, weight: .bold))
                                    .monospacedDigit()
                                    .foregroundColor(accent)
                                Text("Left")
                                    .font(.caption.weight(.medium))
                                    .foregroundColor(secondary)
                            }

                            Spacer()

                            VStack(alignment: .center, spacing: 2) {
                                Text("\(Int(selected.expectedTravelTime / 60))")
                                    .font(.system(.title3, design: .rounded, weight: .bold))
                                    .monospacedDigit()
                                    .foregroundColor(text)
                                Text("min")
                                    .font(.caption.weight(.medium))
                                    .foregroundColor(secondary)
                            }

                            Spacer()

                            VStack(alignment: .trailing, spacing: 2) {
                                Text(etaFormatter.string(from: etaDate))
                                    .font(.system(.title3, design: .rounded, weight: .bold))
                                    .monospacedDigit()
                                    .foregroundColor(text)
                                Text("ETA")
                                    .font(.caption.weight(.medium))
                                    .foregroundColor(secondary)
                            }
                        }
                    }
                    
                    // Linear Progress Bar
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.gray.opacity(0.2))
                                .frame(height: 6)
                            
                            // Mock progress - dynamically tracking remaining distance goes here
                            Capsule()
                                .fill(trip.status == "Started" ? accent : Color.gray.opacity(0.4))
                                .frame(width: trip.status == "Started" ? geo.size.width * 0.15 : 0, height: 6)
                        }
                    }
                    .frame(height: 6)
                    .padding(.top, 4)
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
    }

    @ViewBuilder
    private var expandedTripContent: some View {
        if let trip = activeTrip {
            VStack(spacing: 20) {
                // Header
                HStack {
                    Text("Alternative Routes")
                        .font(.title2.bold())
                        .foregroundColor(text)
                    Spacer()
                    Button(action: { isSheetExpanded = false }) {
                        HStack(spacing: 4) {
                            Image(systemName: "xmark")
                            Text("Close")
                        }
                        .font(.subheadline.bold())
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Color.gray.opacity(0.15), in: Capsule())
                        .foregroundColor(secondary)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 10)
                
                ScrollView(showsIndicators: false) {
                    if isCalculatingRoute {
                        ProgressView().padding(.vertical, 40)
                    } else if !routes.isEmpty {
                        VStack(spacing: 24) {
                            
                            // 🔵 BEST ROUTE CARD
                            if let bestIndex = routes.indices.min(by: { estimatedFuelLiters(for: routes[$0], vehicleType: trip.vehicleType.rawValue) < estimatedFuelLiters(for: routes[$1], vehicleType: trip.vehicleType.rawValue) }) {
                                let bestRoute = routes[bestIndex]
                                let fuel = estimatedFuelLiters(for: bestRoute, vehicleType: trip.vehicleType.rawValue)
                                
                                Button {
                                    selectedRouteIndex = bestIndex
                                    routeSteps = bestRoute.steps.filter { !$0.instructions.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
                                    currentStepIndex = 0
                                    persistSelectedRouteGeometry()
                                } label: {
                                    VStack(spacing: 0) {
                                        // Header
                                        HStack(spacing: 8) {
                                            Image(systemName: "car.fill")
                                            Text("Best Route")
                                                .font(.headline)
                                            Spacer()
                                        }
                                        .padding(.horizontal, 20)
                                        .padding(.vertical, 14)
                                        .background(accent)
                                        .foregroundColor(.white)
                                        
                                        // Body
                                        HStack(spacing: 12) {
                                            Text("\(Int(bestRoute.distance/1000)) km")
                                                .font(.title2.bold())
                                                .foregroundColor(text)
                                            Text("•")
                                                .foregroundColor(.gray)
                                            Text("\(Int(bestRoute.expectedTravelTime/60)) min")
                                                .font(.title3)
                                                .foregroundColor(secondary)
                                            Text("•")
                                                .foregroundColor(.gray)
                                            Text("\(String(format: "%.1f", fuel)) L")
                                                .font(.title3)
                                                .foregroundColor(secondary)
                                            Spacer()
                                        }
                                        .padding(.horizontal, 20)
                                        .padding(.vertical, 20)
                                        .background(card)
                                    }
                                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                                            .stroke(selectedRouteIndex == bestIndex ? accent : subtleBorder, lineWidth: selectedRouteIndex == bestIndex ? 2 : 1)
                                    )
                                    .shadow(color: .black.opacity(0.06), radius: 10, y: 4)
                                }
                                .buttonStyle(PlainButtonStyle())
                                .padding(.horizontal, 24)
                            }
                            
                            // 🚥 ALTERNATIVE ROUTES (SMALL CARDS)
                            if routes.count > 1 {
                                VStack(alignment: .leading, spacing: 16) {
                                    Text("Alternative Routes")
                                        .font(.headline)
                                        .foregroundColor(text)
                                        .padding(.horizontal, 24)
                                    
                                    ScrollView(.horizontal, showsIndicators: false) {
                                        HStack(spacing: 16) {
                                            ForEach(routes.indices.filter {
                                                // Exclude the best route from the small cards if it's identical
                                                let bestIdx = routes.indices.min(by: { estimatedFuelLiters(for: routes[$0], vehicleType: trip.vehicleType.rawValue) < estimatedFuelLiters(for: routes[$1], vehicleType: trip.vehicleType.rawValue) })
                                                return $0 != bestIdx
                                            }, id: \.self) { index in
                                                let option = routes[index]
                                                let fuel = estimatedFuelLiters(for: option, vehicleType: trip.vehicleType.rawValue)
                                                let isSelected = index == selectedRouteIndex
                                                
                                                // Simple logic for cheapest vs balanced
                                                let isCheapest = option === routes.min(by: { estimatedFuelLiters(for: $0, vehicleType: trip.vehicleType.rawValue) < estimatedFuelLiters(for: $1, vehicleType: trip.vehicleType.rawValue) })
                                                let isBalanced = !isCheapest
                                                
                                                Button {
                                                    selectedRouteIndex = index
                                                    routeSteps = option.steps.filter { !$0.instructions.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
                                                    currentStepIndex = 0
                                                    persistSelectedRouteGeometry()
                                                } label: {
                                                    VStack(alignment: .leading, spacing: 14) {
                                                        // Tag
                                                        HStack(spacing: 4) {
                                                            Image(systemName: isCheapest ? "dollarsign.circle.fill" : "bolt.fill")
                                                            Text(isCheapest ? "Cheapest" : "Balanced")
                                                        }
                                                        .font(.caption.bold())
                                                        .padding(.horizontal, 10)
                                                        .padding(.vertical, 6)
                                                        .background(isCheapest ? Color.green.opacity(0.8) : Color.orange.opacity(0.8), in: Capsule())
                                                        .foregroundColor(.white)
                                                        
                                                        // Stats
                                                        HStack(spacing: 6) {
                                                            Text("\(Int(option.distance/1000)) km")
                                                                .font(.headline)
                                                                .foregroundColor(text)
                                                            Text("•")
                                                                .font(.caption)
                                                                .foregroundColor(.gray)
                                                            Text("\(Int(option.expectedTravelTime/60)) min")
                                                                .font(.subheadline)
                                                                .foregroundColor(secondary)
                                                        }
                                                        
                                                        Text("\(String(format: "%.1f", fuel)) L")
                                                            .font(.subheadline.bold())
                                                            .foregroundColor(isCheapest ? .green : .orange)
                                                    }
                                                    .padding(16)
                                                    .background(card)
                                                    .cornerRadius(20)
                                                    .overlay(
                                                        RoundedRectangle(cornerRadius: 20)
                                                            .stroke(isSelected ? accent : subtleBorder, lineWidth: selectedRouteIndex == index ? 2 : 1)
                                                    )
                                                    .shadow(color: .black.opacity(0.04), radius: 8, y: 4)
                                                }
                                                .buttonStyle(PlainButtonStyle())
                                            }
                                        }
                                        .padding(.horizontal, 24)
                                        .padding(.bottom, 8)
                                    }
                                    
                                    // Paging Dots (mock)
                                    HStack(spacing: 6) {
                                        Circle().fill(text).frame(width: 6, height: 6)
                                        Circle().fill(secondary.opacity(0.4)).frame(width: 6, height: 6)
                                        Circle().fill(secondary.opacity(0.4)).frame(width: 6, height: 6)
                                        Circle().fill(secondary.opacity(0.4)).frame(width: 6, height: 6)
                                    }
                                    .frame(maxWidth: .infinity)
                                }
                            }
                        }
                    }
                    
                    // Action Buttons (Accept Trip, etc.)
                    actionButtons(for: trip)
                        .padding(.horizontal, 24)
                        .padding(.top, 16)
                        .padding(.bottom, 30)
                }
            }
        }
    }
    @ViewBuilder
    private func actionButtons(for trip: Trip) -> some View {
        switch trip.status {
        case "pending_driver_ack":
            HStack(spacing: 12) {
                Button(action: { handleTripAcknowledgement(accepted: false) }) {
                    Text("Decline")
                        .font(.headline.bold())
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.gray.opacity(0.15), in: Capsule())
                        .foregroundColor(text)
                }
                
                Button(action: { handleTripAcknowledgement(accepted: true) }) {
                    Text("Accept Trip")
                        .font(.headline.bold())
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(accent, in: Capsule())
                        .foregroundColor(.white)
                }
            }
        case "awaiting_preinspection", "awaiting_inspection":
            Button(action: {}) {
                Text("Vehicle Under Inspection")
                    .font(.headline.bold())
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.orange.opacity(0.15), in: Capsule())
                    .foregroundColor(Color.orange)
            }
            .disabled(true)
        case "pending_manager_approval":
            Button(action: {}) {
                Text("Awaiting Manager Approval")
                    .font(.headline.bold())
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.orange.opacity(0.15), in: Capsule())
                    .foregroundColor(Color.orange)
            }
            .disabled(true)
        case "ready_for_start", "Accepted", "Pending":
            Button(action: { updateTripStatus(to: "Started") }) {
                Text("Start Trip")
                    .font(.title3.bold())
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.green, in: Capsule())
                    .foregroundColor(.white)
            }
        case "Started":
            Button(action: { showEndTripAlert = true }) {
                Text("Complete Trip")
                    .font(.title3.bold())
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(accent, in: Capsule())
                    .foregroundColor(.white)
            }
        case "inspection_failed":
            Button(action: {}) {
                Text("Inspection Failed")
                    .font(.headline.bold())
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.red.opacity(0.15), in: Capsule())
                    .foregroundColor(Color.red)
            }
            .disabled(true)
        default:
            EmptyView()
        }
    }

    private var noTripContent: some View {
        VStack(spacing: 12) {
            Image(systemName: "car.side")
                .font(.largeTitle)
                .foregroundColor(secondary)
            Text("No Active Trips")
                .font(.headline)
                .foregroundColor(text)
            Text("Accept a trip to begin navigation")
                .font(.caption)
                .foregroundColor(secondary)
        }
        .padding(24)
    }

    // MARK: - Fuel Usage

    @ViewBuilder
    private func fuelUsageSection(for route: MKRoute, vehicleType: String) -> some View {
        let selectedFuel = estimatedFuelLiters(for: route, vehicleType: vehicleType)
        let allFuelValues = routes.map { estimatedFuelLiters(for: $0, vehicleType: vehicleType) }
        let minFuel = allFuelValues.min() ?? selectedFuel
        let maxFuel = allFuelValues.max() ?? selectedFuel
        let savedFuel = max(0, maxFuel - selectedFuel)
        let isFuelHeavy = selectedFuel > minFuel + 0.15

        let progress = {
            if maxFuel <= 0 { return 0.0 }
            return min(selectedFuel / maxFuel, 1.0)
        }()

        VStack(alignment: .leading, spacing: 10) {
            Text("Fuel Usage")
                .font(.headline)
                .foregroundColor(secondary)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.gray.opacity(0.16))
                        .frame(height: 12)

                    RoundedRectangle(cornerRadius: 8)
                        .fill(isFuelHeavy ? Color.red : Color.green)
                        .frame(width: geo.size.width * progress, height: 12)
                }
            }
            .frame(height: 12)

            HStack {
                Text(String(format: "Estimated %.1f L", selectedFuel))
                    .font(.subheadline.bold())
                    .foregroundColor(isFuelHeavy ? .red : .green)

                Spacer()

                if savedFuel > 0.05 && !isFuelHeavy {
                    Text(String(format: "✅ Saved %.1f L fuel", savedFuel))
                        .font(.subheadline)
                        .foregroundColor(.green)
                } else if isFuelHeavy {
                    Text(String(format: "⚠️ Uses %.1f L more", selectedFuel - minFuel))
                        .font(.subheadline)
                        .foregroundColor(.red)
                }
            }
        }
        .padding(.top, 4)
    }

    // MARK: - Logic

    private func findActiveTripAndCalculateRoute() {
        let order = ["Started", "Accepted", "ready_for_start", "pending_manager_approval", "awaiting_preinspection", "pending_driver_ack", "Pending", "inspection_failed"]
        for s in order {
            if let t = tripViewModel.trips.first(where: { $0.status == s }) {
                self.activeTrip = t
                break
            }
        }

        guard let trip = activeTrip else { return }

        isCalculatingRoute = true
        let geocoder = CLGeocoder()

        geocoder.geocodeAddressString(trip.startLocation) { startPlacemarks, _ in
            guard let startLoc = startPlacemarks?.first?.location else {
                DispatchQueue.main.async {
                    self.isCalculatingRoute = false
                }
                return
            }

            geocoder.geocodeAddressString(trip.endLocation) { endPlacemarks, _ in
                guard let endLoc = endPlacemarks?.first?.location else {
                    DispatchQueue.main.async {
                        self.isCalculatingRoute = false
                    }
                    return
                }

                DispatchQueue.main.async {
                    self.startCoord = startLoc.coordinate
                    self.endCoord = endLoc.coordinate
                }

                calculateDirections(from: startLoc.coordinate, to: endLoc.coordinate)
            }
        }
    }

    private func calculateDirections(from start: CLLocationCoordinate2D, to end: CLLocationCoordinate2D) {
        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: MKPlacemark(coordinate: start))
        request.destination = MKMapItem(placemark: MKPlacemark(coordinate: end))
        request.transportType = .automobile
        request.requestsAlternateRoutes = true

        MKDirections(request: request).calculate { response, error in
            DispatchQueue.main.async {
                self.isCalculatingRoute = false

                guard let fetchedRoutes = response?.routes, !fetchedRoutes.isEmpty else {
                    print("❌ Route calculation failed: \(error?.localizedDescription ?? "unknown")")
                    return
                }

                self.routes = fetchedRoutes
                self.selectedRouteIndex = 0

                let selected = fetchedRoutes[0]
                self.routeSteps = selected.steps.filter {
                    !$0.instructions.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                }
                self.currentStepIndex = 0
                self.persistSelectedRouteGeometry()

                if self.activeTrip?.status == "Started" {
                    self.locationManager.startMonitoringDestination(coordinate: end)
                    self.locationManager.onGeofenceEntered = {
                        DispatchQueue.main.async {
                            self.showGeofenceAlert = true
                        }
                    }
                }
            }
        }
    }

    private func updateTripStatus(to newStatus: String, completion: (() -> Void)? = nil) {
        guard let trip = activeTrip else { return }

        tripViewModel.updateTripStatus(tripID: trip.id.uuidString, newStatus: newStatus)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            self.activeTrip?.status = newStatus

            if newStatus == "Started" {
                if !self.routes.isEmpty && self.selectedRouteIndex < self.routes.count,
                   let tripID = self.activeTrip?.id.uuidString,
                   let vt = self.activeTrip?.vehicleType.rawValue {
                    self.persistSelectedRouteGeometry()

                    let route = self.routes[self.selectedRouteIndex]
                    FirestoreService.shared.saveRouteMetrics(
                        tripID: tripID,
                        distanceKm: route.distance / 1000,
                        fuelEstimateL: self.estimatedFuelLiters(for: route, vehicleType: vt),
                        durationMin: route.expectedTravelTime / 60
                    )
                }

                if let endCoord = self.endCoord {
                    self.locationManager.startMonitoringDestination(coordinate: endCoord)
                    self.locationManager.onGeofenceEntered = {
                        DispatchQueue.main.async {
                            self.showGeofenceAlert = true
                        }
                    }
                }
            } else if newStatus == "Completed" {
                self.completedVehicleID = self.activeTrip?.vehicleID
                self.completedTripID = self.activeTrip?.id.uuidString
                
                let tripID = self.activeTrip?.id.uuidString ?? ""
                let vehicleID = self.activeTrip?.vehicleID ?? ""
                let maintenanceID = self.activeTrip?.assignedMaintenanceId ?? ""
                
                if !self.routes.isEmpty && self.selectedRouteIndex < self.routes.count,
                   let vt = self.activeTrip?.vehicleType.rawValue {
                    let route = self.routes[self.selectedRouteIndex]
                    self.completedDistanceKm = route.distance / 1000
                    self.completedFuelExpected = self.estimatedFuelLiters(for: route, vehicleType: vt)
                }

                // 🔥 Post-Trip Inspection Logic
                if !tripID.isEmpty && !maintenanceID.isEmpty {
                    let postID = UUID().uuidString
                    
                    // Fetch driver and vehicle names for post-inspection too
                    let db = Firestore.firestore()
                    db.collection("drivers").whereField("id", isEqualTo: self.activeTrip?.driver ?? "").getDocuments { dSnap, _ in
                        let dName = dSnap?.documents.first?.data()["name"] as? String ?? "Driver"
                        
                        db.collection("vehicles").document(vehicleID).getDocument { vSnap, _ in
                            let vName = vSnap?.data()?["vehicleName"] as? String ?? "Vehicle"
                            
                            let postInspection = Inspection(
                                id: postID,
                                tripId: tripID,
                                vehicleId: vehicleID,
                                vehicleName: vName,
                                driverName: dName,
                                type: "post",
                                assignedTo: maintenanceID,
                                status: "pending",
                                checklist: [
                                    ChecklistItem(item: "Brakes", status: "ok"),
                                    ChecklistItem(item: "Body Damage", status: "ok"),
                                    ChecklistItem(item: "Tires", status: "ok"),
                                    ChecklistItem(item: "Interior Cleanliness", status: "ok"),
                                    ChecklistItem(item: "Fuel Level", status: "ok"),
                                    ChecklistItem(item: "Odometer Reading", status: "ok")
                                ],
                                createdAt: Date()
                            )
                            
                            do {
                                try db.collection("inspections").document(postID).setData(from: postInspection)
                                db.collection("trips").document(tripID).updateData([
                                    "postInspectionId": postID
                                ])
                                // Set vehicle to in_maintenance and release driver
                                db.collection("vehicles").document(vehicleID).updateData([
                                    "status": "in Maintenance"
                                ])
                                let driverID = self.activeTrip?.driver ?? ""

                                db.collection("vehicles").document(vehicleID).updateData([
                                    "status": "in Maintenance"
                                ])

                                if !driverID.isEmpty {
                                    db.collection("drivers")
                                        .document(driverID)
                                        .updateData([
                                            "driverStatus": DriverStatus.available.rawValue
                                        ])
                                } else {
                                    print("❌ Driver ID missing — skipping update")
                                }
                            } catch {
                                print("Error creating post-inspection: \(error)")
                            }
                        }
                    }
                }

                self.locationManager.stopMonitoring()
                self.locationManager.stopTracking()
                self.tripJustCompleted = true
                self.routes = []
                self.routeSteps = []
                self.currentStepIndex = 0
                self.activeTrip = nil
            }
            
            completion?()
        }
    }

    // MARK: - Fuel Calculation

    private func estimatedFuelLiters(for route: MKRoute, vehicleType: String) -> Double {
        let distanceKM = route.distance / 1000
        let travelHours = max(route.expectedTravelTime / 3600, 0.1)
        let averageSpeed = distanceKM / travelHours

        let baseMileage = baseMileageForVehicle(vehicleType)

        let speedFactor: Double
        switch averageSpeed {
        case ..<25:
            speedFactor = 1.20
        case ..<40:
            speedFactor = 1.12
        case ..<60:
            speedFactor = 1.00
        case ..<80:
            speedFactor = 1.08
        default:
            speedFactor = 1.18
        }

        let turnCount = Double(route.steps.filter {
            let text = $0.instructions.lowercased()
            return text.contains("left")
                || text.contains("right")
                || text.contains("roundabout")
                || text.contains("merge")
                || text.contains("u-turn")
                || text.contains("exit")
        }.count)

        let maneuverFactor = min(1.0 + (turnCount * 0.0035), 1.14)

        let idealHours = max(distanceKM / 55.0, 0.1)
        let congestionRatio = route.expectedTravelTime / (idealHours * 3600)
        let congestionFactor = min(max(0.95 + ((congestionRatio - 1.0) * 0.28), 0.95), 1.22)

        let rawFuel = (distanceKM / baseMileage) * speedFactor * maneuverFactor * congestionFactor
        return max(rawFuel, 0.1)
    }

    private func baseMileageForVehicle(_ vehicleType: String) -> Double {
        let type = vehicleType.lowercased()

        if type.contains("truck") { return 4.8 }
        if type.contains("lorry") { return 4.5 }
        if type.contains("bus") { return 3.8 }
        if type.contains("van") { return 10.5 }
        if type.contains("suv") { return 11.5 }
        if type.contains("car") { return 15.0 }
        if type.contains("bike") || type.contains("motorcycle") { return 35.0 }

        return 12.0
    }

    private func isLowestFuelRoute(index: Int, vehicleType: String) -> Bool {
        guard index < routes.count else { return false }
        let currentFuel = estimatedFuelLiters(for: routes[index], vehicleType: vehicleType)
        let minFuel = routes.map { estimatedFuelLiters(for: $0, vehicleType: vehicleType) }.min() ?? currentFuel
        return abs(currentFuel - minFuel) < 0.05
    }

    private func persistSelectedRouteGeometry() {
        guard let tripID = activeTrip?.id.uuidString,
              selectedRouteIndex >= 0,
              selectedRouteIndex < routes.count else { return }

        let coords = routes[selectedRouteIndex].polyline.coordinates
        guard !coords.isEmpty else { return }
        FirestoreService.shared.saveSelectedRouteGeometry(tripID: tripID, coordinates: coords)
    }

    // MARK: - Helpers

    private func statusLabel(_ status: String) -> String {
        switch status {
        case "pending_driver_ack": return "Awaiting Acceptance"
        case "awaiting_preinspection", "awaiting_inspection": return "Vehicle Under Inspection"
        case "pending_manager_approval": return "Awaiting Manager Approval"
        case "ready_for_start": return "Vehicle Ready"
        case "Started": return "Trip Active"
        case "Accepted": return "Trip Accepted"
        case "inspection_failed": return "Inspection Failed"
        default: return status
        }
    }

    private func statusColor(_ status: String) -> Color {
        switch status {
        case "pending_driver_ack": return .orange
        case "awaiting_preinspection", "awaiting_inspection": return .orange
        case "pending_manager_approval": return .orange
        case "ready_for_start": return .green
        case "Started": return .green
        case "Accepted": return .cyan
        case "inspection_failed": return .red
        default: return .orange
        }
    }

    private func handleTripAcknowledgement(accepted: Bool) {
        guard let trip = activeTrip else { return }
        
        if accepted {
            // 1. Move to awaiting inspection
            updateTripStatus(to: "awaiting_preinspection") {
                // 2. Create the PRE-inspection task as soon as trip status is updated
                let db = Firestore.firestore()
                let inspectionID = UUID().uuidString
                let vehicleID = trip.vehicleID
                let maintenanceID = trip.assignedMaintenanceId ?? ""
                
                // Fetch driver and vehicle names for a better UI experience for maintenance personnel
                db.collection("drivers").whereField("id", isEqualTo: trip.driver).getDocuments { dSnap, _ in
                    let dName = dSnap?.documents.first?.data()["name"] as? String ?? "Driver (\(trip.driver.prefix(4)))"
                    
                    db.collection("vehicles").document(vehicleID).getDocument { vSnap, _ in
                        let vName = vSnap?.data()?["vehicleName"] as? String ?? "Vehicle (\(vehicleID.prefix(4)))"
                        
                        let preInspection = Inspection(
                            id: inspectionID,
                            tripId: trip.id.uuidString,
                            vehicleId: vehicleID,
                            vehicleName: vName,
                            driverName: dName,
                            type: "pre",
                            assignedTo: maintenanceID,
                            status: "pending",
                            checklist: [
                                ChecklistItem(item: "Brakes", status: "ok"),
                                ChecklistItem(item: "Tires", status: "ok"),
                                ChecklistItem(item: "Engine Oil", status: "ok"),
                                ChecklistItem(item: "Lights & Signals", status: "ok"),
                                ChecklistItem(item: "Fuel Level", status: "ok")
                            ],
                            createdAt: Date()
                        )
                        
                        do {
                            try db.collection("inspections").document(inspectionID).setData(from: preInspection)
                            db.collection("trips").document(trip.id.uuidString).updateData([
                                "preInspectionId": inspectionID,
                                "inspectionStatus": "pending"
                            ])
                            
                            // 3. Mark vehicle as in maintenance and driver as on_trip (busy)
                            db.collection("vehicles").document(vehicleID).updateData(["status": "in Maintenance"])
                            db.collection("drivers").document(trip.driver).updateData(["driverStatus": DriverStatus.on_trip.rawValue])
                            
                            // 4. Notify Maintenance Personnel
                            NotificationViewModel.sendNotification(
                                type: .newInspectionAssigned,
                                title: "New Pre-Inspection Task",
                                message: "Driver has accepted trip. Please inspect \(vName) for \(dName).",
                                recipientRole: "maintenance",
                                recipientID: maintenanceID,
                                relatedID: inspectionID
                            )
                        } catch {
                            print("❌ Error creating pre-inspection: \(error)")
                        }
                    }
                }
            }
        } else {
            // Reject trip
            updateTripStatus(to: "Declined")
        }
    }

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

private extension MKPolyline {
    var coordinates: [CLLocationCoordinate2D] {
        let count = pointCount
        guard count > 0 else { return [] }
        var coords = Array(repeating: CLLocationCoordinate2D(), count: count)
        getCoordinates(&coords, range: NSRange(location: 0, length: count))
        return coords
    }
}

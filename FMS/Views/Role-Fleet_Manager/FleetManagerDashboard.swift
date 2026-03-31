import SwiftUI
import MapKit
import CoreLocation

private let fleetAccent = Color(red: 0.10, green: 0.65, blue: 0.85)
private let cardGreen = Color(red: 0.20, green: 0.75, blue: 0.45)
private let cardBlue = Color(red: 0.25, green: 0.55, blue: 0.95)
private let cardOrange = Color(red: 0.95, green: 0.60, blue: 0.20)

struct FleetManagerDashboard: View {

    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject var authVM: AuthViewModel
    @StateObject private var vehicleViewModel = VehicleViewModel()
    @StateObject private var driverViewModel  = DriverViewModel()
    @StateObject private var tripViewModel    = TripViewModel()
    @StateObject private var notificationVM   = NotificationViewModel()
    @StateObject private var maintenanceVM    = MaintenanceViewModel()

    @State private var showCreateTrip = false
    @State private var showAddVehicle = false
    @State private var showAddStaff = false
    @State private var showCreateWorkOrder = false
    @State private var showLiveTripsFullScreen = false
    @State private var maintenanceRequests: [MaintenanceRequestModel] = []
    @State private var fuelLogs: [FuelLog] = []
    @State private var driverNameMap: [String: String] = [:]  // driverID -> name
    
    // Live map geocoded coordinates: tripID -> coordinate
    @State private var geocodedCoordinates: [String: CLLocationCoordinate2D] = [:]
    @State private var mapPosition: MapCameraPosition = .region(MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 20.59, longitude: 78.96),
        span: MKCoordinateSpan(latitudeDelta: 5.0, longitudeDelta: 5.0)
    ))

    private var availableVehicles: Int {
        vehicleViewModel.vehicles.filter { $0.status == .available }.count
    }
    private var availableDrivers: Int {
        driverViewModel.drivers.filter { $0.driverStatus == .available }.count
    }
    private var maintenanceVehicles: Int {
        vehicleViewModel.vehicles.filter { $0.status == .inMaintenance }.count
    }
    private var activeTripsCount: Int {
        tripViewModel.trips.filter {
            let s = $0.status.lowercased()
            return s == "active" || s == "started" || s == "accepted" || s == "in progress"
        }.count
    }
    private var activeTrips: [Trip] {
        tripViewModel.trips.filter {
            let s = $0.status.lowercased()
            return s == "active" || s == "started" || s == "accepted"
        }
    }
    private var pendingMaintenanceCount: Int {
        maintenanceVM.assignments.filter { $0.status == MaintenanceTaskStatus.pending }.count
    }
    private var totalWorkOrdersCount: Int {
        maintenanceVM.assignments.count
    }
    
    // Delayed trips: status is Started but endDate has passed
    private var delayedTrips: [Trip] {
        tripViewModel.trips.filter {
            $0.status == "Started" && $0.endDate < Date()
        }
    }
    
    // Vehicles with any document expiring within 7 days
    private var expiringVehicles: [(Vehicle, String)] {
        let threshold = Date().addingTimeInterval(7 * 24 * 60 * 60)
        var results: [(Vehicle, String)] = []
        for vehicle in vehicleViewModel.vehicles {
            if vehicle.rcExpiryDate <= threshold {
                results.append((vehicle, "RC"))
            }
            if vehicle.pollutionExpiryDate <= threshold {
                results.append((vehicle, "Pollution Certificate"))
            }
            if vehicle.insuranceExpiryDate <= threshold {
                results.append((vehicle, "Insurance"))
            }
            if vehicle.permitExpiryDate <= threshold {
                results.append((vehicle, "Permit"))
            }
        }
        return results
    }
    
    @State private var hasCheckedAlerts = false
    
    // Fuel Analytics
    private var totalDistance: Double {
        fuelLogs.map { $0.distanceKm }.reduce(0, +)
    }
    private var totalExpectedFuel: Double {
        fuelLogs.map { $0.expectedFuelL }.reduce(0, +)
    }
    private var totalActualFuel: Double {
        fuelLogs.map { $0.fuelUsedL }.reduce(0, +)
    }
    private var totalCost: Double {
        fuelLogs.map { $0.costINR }.reduce(0, +)
    }
    private var isEfficient: Bool {
        totalActualFuel <= totalExpectedFuel
    }
    private var greeting: String {
        let name = authVM.userName.isEmpty ? "there" : authVM.userName
        let hour = Calendar.current.component(.hour, from: Date())
        if hour < 12 { return "Good morning, \(name)" }
        if hour < 17 { return "Good afternoon, \(name)" }
        return "Good evening, \(name)"
    }

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 24) {

                ScreenHeaderView(title: "Overview") {
                    NavigationLink(destination: NotificationsView(userRole: "fleetmanager", userID: "")) {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: "bell.fill")
                                .font(.body.weight(.medium))
                                .foregroundStyle(fleetAccent)
                            if notificationVM.unreadCount > 0 {
                                Text("\(notificationVM.unreadCount)")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(.white)
                                    .padding(4)
                                    .background(Color.red, in: Circle())
                                    .offset(x: 8, y: -8)
                            }
                        }
                    }
                }

                headerSection

                summaryCardsRow

                quickActionsSection

                activeTripsSection

                liveFleetMapSection

                fleetAnalyticsSection
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 100)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(AppColors.screenBackground(for: colorScheme).ignoresSafeArea())
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            vehicleViewModel.fetchVehicles()
            driverViewModel.fetchDrivers()
            tripViewModel.fetchTrips()
            notificationVM.fetchNotifications(forRole: "fleetmanager", userID: "")
            buildDriverNameMap()
            FirestoreService.shared.fetchFuelLogs { logs in
                self.fuelLogs = logs
            }
            // Check for alerts after data loads
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                if !hasCheckedAlerts {
                    checkAndSendAlerts()
                    hasCheckedAlerts = true
                }
            }
        }
        .sheet(isPresented: $showCreateTrip) {
            AddEditTripView(tripViewModel: tripViewModel, trip: nil)
        }
        .sheet(isPresented: $showAddVehicle) {
            AddEditVehicleView(vehicle: nil)
                .environmentObject(vehicleViewModel)
        }
        .sheet(isPresented: $showAddStaff) {
            AddStaffView(driverViewModel: driverViewModel) {
                driverViewModel.fetchDrivers()
            }
        }
        .sheet(isPresented: $showCreateWorkOrder) {
            FleetCreateWorkOrderView()
        }
        .fullScreenCover(isPresented: $showLiveTripsFullScreen) {
            NavigationStack {
                LiveTripsView()
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            Button("Close") {
                                showLiveTripsFullScreen = false
                            }
                        }
                    }
            }
        }
        .onChange(of: tripViewModel.trips) { _, _ in
            buildDriverNameMap()
            geocodeActiveTrips()
        }

    }
    
    // MARK: - Alert Banners Section
    
    private var alertBannersSection: some View {
        VStack(spacing: 8) {
            // Delayed Trips
            ForEach(delayedTrips) { trip in
                HStack(spacing: 10) {
                    Image(systemName: "clock.badge.exclamationmark")
                        .foregroundColor(.white)
                        .font(.body.weight(.semibold))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Trip Delayed")
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(.white)
                        Text("\(driverName(for: trip)) • \(trip.startLocation) → \(trip.endLocation)")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.85))
                            .lineLimit(1)
                    }
                    Spacer()
                }
                .padding(12)
                .background(Color.red, in: RoundedRectangle(cornerRadius: 12))
            }
            
            // Expiring Vehicle Documents
            ForEach(Array(expiringVehicles.prefix(5).enumerated()), id: \.offset) { _, item in
                let (vehicle, docType) = item
                let daysLeft = Calendar.current.dateComponents([.day], from: Date(), to: expiryDate(for: vehicle, docType: docType)).day ?? 0
                HStack(spacing: 10) {
                    Image(systemName: "calendar.badge.exclamationmark")
                        .foregroundColor(.white)
                        .font(.body.weight(.semibold))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(docType) Expiring Soon")
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(.white)
                        Text("\(vehicle.vehicleName) — \(daysLeft <= 0 ? "Expired" : "\(daysLeft) days left")")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.85))
                    }
                    Spacer()
                }
                .padding(12)
                .background(daysLeft <= 0 ? Color.red : Color.orange, in: RoundedRectangle(cornerRadius: 12))
            }
        }
    }
    
    private func expiryDate(for vehicle: Vehicle, docType: String) -> Date {
        switch docType {
        case "RC": return vehicle.rcExpiryDate
        case "Pollution Certificate": return vehicle.pollutionExpiryDate
        case "Insurance": return vehicle.insuranceExpiryDate
        case "Permit": return vehicle.permitExpiryDate
        default: return vehicle.rcExpiryDate
        }
    }
    
    // MARK: - Send Alert Notifications
    
    private func checkAndSendAlerts() {
        // Trip delay notifications
        for trip in delayedTrips {
            NotificationViewModel.sendNotification(
                type: .tripDelayed,
                title: "Trip Delayed",
                message: "Trip from \(trip.startLocation) to \(trip.endLocation) has exceeded its scheduled end time.",
                recipientRole: "fleetmanager",
                relatedID: trip.id.uuidString
            )
        }
        
        // Expiring vehicle document notifications
        for (vehicle, docType) in expiringVehicles {
            let daysLeft = Calendar.current.dateComponents([.day], from: Date(), to: expiryDate(for: vehicle, docType: docType)).day ?? 0
            NotificationViewModel.sendNotification(
                type: .inspectionDueAlert,
                title: "\(docType) Expiring Soon",
                message: "\(vehicle.vehicleName)'s \(docType) \(daysLeft <= 0 ? "has expired" : "expires in \(daysLeft) days"). Schedule inspection.",
                recipientRole: "fleetmanager",
                relatedID: vehicle.id.uuidString
            )
        }
    }
    
    // MARK: - Driver Name Mapping
    
    private func buildDriverNameMap() {
        for trip in tripViewModel.trips where !trip.driver.isEmpty {
            if driverNameMap[trip.driver] == nil {
                // Look up the driver name
                if let driver = driverViewModel.drivers.first(where: { $0.id == trip.driver }) {
                    driverNameMap[trip.driver] = driver.name
                }
            }
        }
    }
    
    private func driverName(for trip: Trip) -> String {
        if let name = driverNameMap[trip.driver], !name.isEmpty {
            return name
        }
        return trip.driver.isEmpty ? "Unassigned" : "Driver \(String(trip.driver.prefix(6)))"
    }
    
    // MARK: - Geocode Active Trips for Map
    
    private func geocodeActiveTrips() {
        let tripsToGeocode = activeTrips
        var pendingCount = 0
        var completedCount = 0
        
        for trip in tripsToGeocode {
            let tripKey = trip.id.uuidString
            
            // Skip if we already have coordinates (from Firestore or prior geocoding)
            if trip.currentLat != nil && trip.currentLng != nil {
                geocodedCoordinates[tripKey] = CLLocationCoordinate2D(
                    latitude: trip.currentLat!,
                    longitude: trip.currentLng!
                )
                continue
            }
            
            // Skip if already geocoded
            if geocodedCoordinates[tripKey] != nil { continue }
            
            pendingCount += 1
            
            // Geocode start location
            let geocoder = CLGeocoder()
            geocoder.geocodeAddressString(trip.startLocation) { placemarks, _ in
                if let coord = placemarks?.first?.location?.coordinate {
                    DispatchQueue.main.async {
                        self.geocodedCoordinates[tripKey] = coord
                        completedCount += 1
                        // Update map position after all geocoding completes
                        if completedCount >= pendingCount {
                            self.updateMapPosition()
                        }
                    }
                } else {
                    DispatchQueue.main.async {
                        completedCount += 1
                        if completedCount >= pendingCount {
                            self.updateMapPosition()
                        }
                    }
                }
            }
        }
        
        // If nothing needed geocoding, still update the map position
        if pendingCount == 0 {
            updateMapPosition()
        }
    }
    
    private func updateMapPosition() {
        let mappableTrips = activeTrips.filter { coordinateForTrip($0) != nil }
        let coords = mappableTrips.compactMap { coordinateForTrip($0) }
        
        guard !coords.isEmpty else {
            mapPosition = .region(MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: 20.59, longitude: 78.96),
                span: MKCoordinateSpan(latitudeDelta: 5.0, longitudeDelta: 5.0)
            ))
            return
        }
        
        if coords.count == 1 {
            mapPosition = .region(MKCoordinateRegion(
                center: coords[0],
                span: MKCoordinateSpan(latitudeDelta: 0.15, longitudeDelta: 0.15)
            ))
        } else {
            // Compute bounding region for all coordinates
            let minLat = coords.map { $0.latitude }.min()!
            let maxLat = coords.map { $0.latitude }.max()!
            let minLng = coords.map { $0.longitude }.min()!
            let maxLng = coords.map { $0.longitude }.max()!
            
            let center = CLLocationCoordinate2D(
                latitude: (minLat + maxLat) / 2,
                longitude: (minLng + maxLng) / 2
            )
            let span = MKCoordinateSpan(
                latitudeDelta: max((maxLat - minLat) * 1.5, 0.1),
                longitudeDelta: max((maxLng - minLng) * 1.5, 0.1)
            )
            mapPosition = .region(MKCoordinateRegion(center: center, span: span))
        }
    }
    
    private func coordinateForTrip(_ trip: Trip) -> CLLocationCoordinate2D? {
        if let lat = trip.currentLat, let lng = trip.currentLng {
            let liveCoord = CLLocationCoordinate2D(latitude: lat, longitude: lng)
            if isIndiaCoordinate(liveCoord) {
                return liveCoord
            }
        }
        if let geocoded = geocodedCoordinates[trip.id.uuidString], isIndiaCoordinate(geocoded) {
            return geocoded
        }
        return nil
    }

    /// Keep dashboard map centered on India operations and ignore outlier geocodes.
    private func isIndiaCoordinate(_ coordinate: CLLocationCoordinate2D) -> Bool {
        (6.0...38.5).contains(coordinate.latitude) &&
        (68.0...98.5).contains(coordinate.longitude)
    }

    private var headerSection: some View {
        Text(greeting)
            .font(.subheadline)
            .foregroundStyle(.secondary)
    }

    private var summaryCardsRow: some View {
        GeometryReader { geometry in
            let cardWidth = (geometry.size.width - 24) / 3
            HStack(spacing: 12) {
                NavigationLink(destination: VehicleListView(initialFilter: .available)) {
                    SummaryCard(
                        icon: "truck.box.fill",
                        iconColor: fleetAccent,
                        value: "\(availableVehicles)",
                        label: "Available Vehicles"
                    )
                    .frame(width: cardWidth, height: 118)
                }
                .buttonStyle(.plain)

                NavigationLink(destination: StaffListView(initialRole: .drivers)) {
                    SummaryCard(
                        icon: "person.2.fill",
                        iconColor: fleetAccent,
                        value: "\(availableDrivers)",
                        label: "Available Drivers"
                    )
                    .frame(width: cardWidth, height: 118)
                }
                .buttonStyle(.plain)

                NavigationLink(destination: FleetMaintenanceView()) {
                    SummaryCard(
                        icon: "wrench.fill",
                        iconColor: fleetAccent,
                        value: "\(pendingMaintenanceCount)",
                        label: "Pending Maintenance"
                    )
                    .frame(width: cardWidth, height: 118)
                }
                .buttonStyle(.plain)
            }
        }
        .frame(height: 118)
    }

    private var quickActionsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeaderView(title: "Quick Actions")

            HStack(spacing: 12) {
                QuickActionButton(icon: "plus.circle.fill", iconColor: fleetAccent, label: "Create Trip") {
                    showCreateTrip = true
                }
                .buttonStyle(.plain)
                Button {
                    showAddVehicle = true
                } label: {
                    QuickActionLabel(icon: "car.fill", iconColor: fleetAccent, label: "Add Vehicle")
                }
                .buttonStyle(.plain)

                Button {
                    showAddStaff = true
                } label: {
                    QuickActionLabel(icon: "person.badge.plus", iconColor: fleetAccent, label: "Add Staff")
                }
                .buttonStyle(.plain)

                Button {
                    showCreateWorkOrder = true
                } label: {
                    QuickActionLabel(icon: "wrench.and.screwdriver.fill", iconColor: fleetAccent, label: "Work Order")
                }
                .buttonStyle(.plain)
            }
        }
    }


    private var activeTripsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "map.fill")
                        .font(.subheadline)
                        .foregroundStyle(fleetAccent)
                    Text("Active Trips")
                        .font(.title3)
                        .fontWeight(.semibold)
                }
                Spacer()
                NavigationLink(destination: TripListView()) {
                    Text("See All")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(fleetAccent)
                }
            }

            if activeTrips.isEmpty {
                Text("No active trips")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 12)
            } else {
                VStack(spacing: 10) {
                    ForEach(activeTrips.prefix(5)) { trip in
                        NavigationLink(destination: TripDetailsView(trip: trip)) {
                            DashboardTripCard(
                                trip: trip,
                                driverName: driverName(for: trip)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var maintenanceCard: some View {
        MaintenanceCardView(
            dueForServiceCount: pendingMaintenanceCount,
            workOrdersCount: totalWorkOrdersCount
        )
    }

    private var liveFleetMapSection: some View {
        // Build mappable trips: those with Firestore coords OR geocoded coords
        let mappableTrips = activeTrips.filter { coordinateForTrip($0) != nil }

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "location.fill")
                    .font(.subheadline)
                    .foregroundStyle(fleetAccent)
                Text("Live Fleet Map")
                    .font(.title3)
                    .fontWeight(.semibold)
                Spacer()
                HStack(spacing: 4) {
                    Circle()
                        .fill(mappableTrips.isEmpty ? .secondary : cardGreen)
                        .frame(width: 6, height: 6)
                    Text(mappableTrips.isEmpty ? "NO ACTIVE" : "\(mappableTrips.count) LIVE")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(mappableTrips.isEmpty ? .secondary : cardGreen)
                }
            }

            if mappableTrips.isEmpty && activeTrips.isEmpty {
                // Empty state
                VStack(spacing: 10) {
                    Image(systemName: "map")
                        .font(.system(size: 32))
                        .foregroundStyle(fleetAccent.opacity(0.9))
                    Text("No active trips to display")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 180)
                .background(AppColors.cardBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .onTapGesture {
                    showLiveTripsFullScreen = true
                }
            } else if mappableTrips.isEmpty && !activeTrips.isEmpty {
                // Geocoding in progress
                VStack(spacing: 10) {
                    ProgressView()
                    Text("Locating \(activeTrips.count) active trips...")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 180)
                .background(AppColors.cardBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .onTapGesture {
                    showLiveTripsFullScreen = true
                }
            } else {
                ZStack {
                    Map(position: $mapPosition) {
                        ForEach(mappableTrips) { trip in
                            if let coord = coordinateForTrip(trip) {
                                Annotation(
                                    driverName(for: trip),
                                    coordinate: coord
                                ) {
                                    LiveMapPin()
                                }
                            }
                        }
                    }
                    .frame(height: 200)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(AppColors.cardBorder(for: colorScheme), lineWidth: 1)
                    )
                    .allowsHitTesting(false)
                }
                .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .onTapGesture {
                    showLiveTripsFullScreen = true
                }
            }
        }
    }

    private var fleetAnalyticsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Fleet Analytics")
                .font(.headline)
            
            HStack(spacing: 16) {
                NavigationLink(destination: FleetFuelAnalyticsView()) {
                    AnalyticsCard(
                        title: "Efficiency",
                        value: isEfficient ? "Optimal" : "Review",
                        subtitle: "\(Int(totalActualFuel))L / \(Int(totalExpectedFuel))L",
                        progress: CGFloat(min(totalActualFuel / max(totalExpectedFuel, 1), 1.0)),
                        color: isEfficient ? cardGreen : Color.red
                    )
                }
                .buttonStyle(.plain)
                
                AnalyticsCard(
                    title: "Utilization",
                    value: "\(Int((Double(activeTripsCount) / max(Double(vehicleViewModel.vehicles.count), 1)) * 100))%",
                    subtitle: "\(activeTripsCount) of \(vehicleViewModel.vehicles.count) in use",
                    progress: CGFloat(Double(activeTripsCount) / max(Double(vehicleViewModel.vehicles.count), 1)),
                    color: cardBlue
                )
            }
        }
    }

    private struct AnalyticsCard: View {
        @Environment(\.colorScheme) private var colorScheme
        let title: String
        let value: String
        let subtitle: String
        let progress: CGFloat
        let color: Color
        
        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(title)
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                    Spacer()
                    Circle()
                        .stroke(color.opacity(0.15), lineWidth: 3)
                        .frame(width: 24, height: 24)
                        .overlay(
                            Circle()
                                .trim(from: 0, to: progress)
                                .stroke(color, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                        )
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(value)
                        .font(.headline)
                    Text(subtitle)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(AppColors.cardBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 16))
        }
    }
}

private struct MaintenanceCardView: View {
    @Environment(\.colorScheme) private var colorScheme
    let dueForServiceCount: Int
    let workOrdersCount: Int

    private var maintenanceAccent: Color { Color(red: 0.95, green: 0.60, blue: 0.20) }
    private var dueColor: Color { Color(red: 0.55, green: 0.65, blue: 0.25) }
    private var workOrderColor: Color { Color(red: 0.28, green: 0.42, blue: 0.65) }

    var body: some View {
        NavigationLink(destination: FleetMaintenanceView()) {
            HStack(spacing: 0) {
                maintenanceAccent
                    .frame(width: 4)
                    .frame(maxHeight: .infinity)

                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .center, spacing: 14) {
                        Image(systemName: "wrench.and.screwdriver.fill")
                            .font(.title3)
                            .foregroundStyle(fleetAccent)
                            .frame(width: 40, height: 40)
                            .background(maintenanceAccent.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Maintenance")
                                .font(.headline)
                                .fontWeight(.semibold)
                                .foregroundStyle(.primary)
                            Text("View details")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        Image(systemName: "chevron.right")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(fleetAccent.opacity(0.8))
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 16)
                    .padding(.bottom, 12)

                    HStack(spacing: 12) {
                        MaintenanceStatPill(value: dueForServiceCount, label: "Pending Tasks", color: dueColor)
                        MaintenanceStatPill(value: workOrdersCount, label: "Total Work Orders", color: workOrderColor)
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)
                }
            }
            .background(AppColors.cardBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(AppColors.cardBorder(for: colorScheme), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

private struct MaintenanceStatPill: View {
    let value: Int
    let label: String
    let color: Color

    var body: some View {
        HStack(spacing: 8) {
            Text("\(value)")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundStyle(color)
            Text(label)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(color.opacity(0.15), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

private struct DashboardTripCard: View {
    @Environment(\.colorScheme) private var colorScheme
    let trip: Trip
    let driverName: String

    private var tripIDDisplay: String {
        let suffix = String(trip.id.uuidString.suffix(3)).uppercased()
        return "TRP-\(suffix)"
    }

    private var timeRemaining: String {
        trip.eta.isEmpty ? "—" : trip.eta
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "person.circle.fill")
                .font(.title2)
                .foregroundStyle(fleetAccent)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(tripIDDisplay)
                        .font(.subheadline.weight(.semibold))
                    StatusBadgeView(status: trip.status, fontSize: .caption2)
                }
                Text(driverName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("\(trip.startLocation) → \(trip.endLocation)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            HStack(spacing: 4) {
                Image(systemName: "clock")
                    .font(.caption2)
                Text(formatDuration(trip.eta))
                    .font(.caption)
            }
            .foregroundStyle(.secondary)
        }
        .padding(14)
        .background(AppColors.cardBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(AppColors.cardBorder(for: colorScheme), lineWidth: 1)
        )
    }

    private func formatDuration(_ etaString: String) -> String {
        // Filter only digits for parsing to Int
        let digits = etaString.filter { "0123456789".contains($0) }
        if let mins = Int(digits) {
            if mins < 60 {
                return "\(mins) min"
            } else if mins < 1440 {
                let hrs = mins / 60
                let rmin = mins % 60
                if rmin == 0 { return "\(hrs) hr" }
                return "\(hrs) hr \(rmin) min"
            } else {
                let days = mins / 1440
                let rem = mins % 1440
                let hrs = rem / 60
                if hrs == 0 { return "\(days) day" }
                return "\(days) day \(hrs) hr"
            }
        }
        return etaString.isEmpty ? "—" : etaString
    }
}

private struct SummaryCard: View {
    @Environment(\.colorScheme) private var colorScheme
    let icon: String
    let iconColor: Color
    let value: String
    let label: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(iconColor)
                .frame(width: 40, height: 40)
                .background(iconColor.opacity(0.15), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            Text(value)
                .font(.title2.weight(.bold))
                .foregroundStyle(.primary)

            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(14)
        .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .background(AppColors.cardBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .clipped()
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(AppColors.cardBorder(for: colorScheme), lineWidth: 1)
        )
    }
}

private struct SectionHeaderView: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.title3)
            .fontWeight(.semibold)
            .foregroundStyle(.primary)
    }
}

private struct QuickActionButton: View {
    let icon: String
    let iconColor: Color
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            QuickActionLabel(icon: icon, iconColor: iconColor, label: label)
        }
        .buttonStyle(.plain)
    }
}

private struct QuickActionLabel: View {
    @Environment(\.colorScheme) private var colorScheme
    let icon: String
    let iconColor: Color
    let label: String

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(iconColor)
                .frame(width: 32, height: 32)
            Text(label)
                .font(.caption2.weight(.medium))
                .foregroundStyle(.primary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(AppColors.cardBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(AppColors.cardBorder(for: colorScheme), lineWidth: 1)
        )
    }
}

// MARK: - Live Map Pin

private struct LiveMapPin: View {
    var body: some View {
        ZStack {
            Circle()
                .fill(fleetAccent)
                .frame(width: 34, height: 34)
            Circle()
                .fill(fleetAccent.opacity(0.3))
                .frame(width: 44, height: 44)
            Image(systemName: "car.fill")
                .foregroundStyle(.white)
                .font(.system(size: 14, weight: .semibold))
        }
        .shadow(color: fleetAccent.opacity(0.4), radius: 6, x: 0, y: 3)
    }
}

struct FleetManagerView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationStack {
            FleetManagerDashboard()
                .environmentObject(AuthViewModel())
        }
    }
}

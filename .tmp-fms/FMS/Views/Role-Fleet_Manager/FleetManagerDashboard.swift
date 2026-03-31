import SwiftUI
import MapKit

private let fleetAccent = Color(red: 0.10, green: 0.65, blue: 0.85)
private let cardGreen = Color(red: 0.20, green: 0.75, blue: 0.45)
private let cardBlue = Color(red: 0.25, green: 0.55, blue: 0.95)
private let cardOrange = Color(red: 0.95, green: 0.60, blue: 0.20)

struct FleetManagerDashboard: View {

    @EnvironmentObject var authVM: AuthViewModel
    @StateObject private var vehicleViewModel = VehicleViewModel()
    @StateObject private var driverViewModel  = DriverViewModel()
    @StateObject private var tripViewModel    = TripViewModel()

    @State private var showCreateTrip = false
    @State private var maintenanceRequests: [MaintenanceRequestModel] = []

    private var availableVehicles: Int {
        vehicleViewModel.vehicles.filter { $0.status == .available }.count
    }
    private var maintenanceVehicles: Int {
        vehicleViewModel.vehicles.filter { $0.status == .inMaintenance }.count
    }
    private var activeTripsCount: Int {
        tripViewModel.trips.filter { $0.status.lowercased() == "active" }.count
    }
    private var activeTrips: [Trip] {
        tripViewModel.trips.filter { $0.status.lowercased() == "active" }
    }
    private var dueForServiceCount: Int {
        maintenanceRequests.filter { $0.status.rawValue == "Pending" }.count
    }
    private var workOrdersCount: Int {
        maintenanceRequests.filter { $0.status.rawValue == "In Progress" || $0.status.rawValue == "Completed" }.count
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
                    Button(action: { /* Notifications */ }) {
                        Image(systemName: "bell.fill")
                            .font(.body.weight(.medium))
                            .foregroundStyle(.primary)
                    }
                }

                headerSection

                liveFleetMapSection

                summaryCardsRow

                quickActionsSection

                activeTripsSection

                maintenanceCard

                Spacer(minLength: 20)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 100)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            vehicleViewModel.fetchVehicles()
            driverViewModel.fetchDrivers()
            tripViewModel.fetchTrips()
            FirestoreService.shared.fetchMaintenanceRequests { requests in
                DispatchQueue.main.async { self.maintenanceRequests = requests }
            }
        }
        .sheet(isPresented: $showCreateTrip) {
            AddEditTripView(tripViewModel: tripViewModel, trip: nil)
        }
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
                SummaryCard(
                    icon: "truck.box.fill",
                    iconColor: cardGreen,
                    value: "\(availableVehicles)",
                    label: "Available Vehicles"
                )
                .frame(width: cardWidth, height: 118)

                SummaryCard(
                    icon: "paperplane.fill",
                    iconColor: cardBlue,
                    value: "\(activeTripsCount)",
                    label: "Active Trips"
                )
                .frame(width: cardWidth, height: 118)

                SummaryCard(
                    icon: "wrench.and.screwdriver.fill",
                    iconColor: cardOrange,
                    value: "\(maintenanceVehicles)",
                    label: "In Maintenance"
                )
                .frame(width: cardWidth, height: 118)
            }
        }
        .frame(height: 118)
    }

    private var quickActionsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeaderView(title: "Quick Actions")

            HStack(spacing: 12) {
                QuickActionButton(icon: "plus.circle.fill", iconColor: cardGreen, label: "Create Trip") {
                    showCreateTrip = true
                }
                .buttonStyle(.plain)
                NavigationLink(destination: AddEditVehicleView(vehicle: nil).environmentObject(vehicleViewModel)) {
                    QuickActionLabel(icon: "car.fill", iconColor: cardBlue, label: "Add Vehicle")
                }
                .buttonStyle(.plain)
                NavigationLink(destination: AddEditDriverView(viewModel: driverViewModel, driver: nil)) {
                    QuickActionLabel(icon: "person.badge.plus", iconColor: Color.purple, label: "Add Driver")
                }
                .buttonStyle(.plain)
                NavigationLink(destination: MaintenanceRequest()) {
                    QuickActionLabel(icon: "doc.badge.plus", iconColor: cardOrange, label: "Work Order")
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
                        .foregroundStyle(cardBlue)
                    Text("Active Trips")
                        .font(.title3)
                        .fontWeight(.semibold)
                }
                Spacer()
                NavigationLink(destination: TripListView()) {
                    Text("See All")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(cardGreen)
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
                            DashboardTripCard(trip: trip)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var maintenanceCard: some View {
        MaintenanceCardView(
            dueForServiceCount: dueForServiceCount,
            workOrdersCount: workOrdersCount
        )
    }

    private var liveFleetMapSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "chart.bar.doc.horizontal.fill")
                    .font(.subheadline)
                    .foregroundStyle(cardGreen)
                Text("Live Fleet Map")
                    .font(.title3)
                    .fontWeight(.semibold)
                Spacer()
                HStack(spacing: 4) {
                    Circle()
                        .fill(cardGreen)
                        .frame(width: 6, height: 6)
                    Text("LIVE")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(cardGreen)
                }
            }

            Map(initialPosition: .region(MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: 12.97, longitude: 77.59),
                span: MKCoordinateSpan(latitudeDelta: 0.1, longitudeDelta: 0.1)
            )))
            .frame(height: 200)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .allowsHitTesting(false)
        }
    }
}

private struct MaintenanceCardView: View {
    let dueForServiceCount: Int
    let workOrdersCount: Int

    private var maintenanceAccent: Color { Color(red: 0.95, green: 0.60, blue: 0.20) }
    private var dueColor: Color { Color(red: 0.55, green: 0.65, blue: 0.25) }
    private var workOrderColor: Color { Color(red: 0.28, green: 0.42, blue: 0.65) }

    var body: some View {
        NavigationLink(destination: MaintenanceRequest()) {
            HStack(spacing: 0) {
                maintenanceAccent
                    .frame(width: 4)
                    .frame(maxHeight: .infinity)

                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .center, spacing: 14) {
                        Image(systemName: "wrench.and.screwdriver.fill")
                            .font(.title3)
                            .foregroundStyle(maintenanceAccent)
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
                            .foregroundStyle(.tertiary)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 16)
                    .padding(.bottom, 12)

                    HStack(spacing: 12) {
                        MaintenanceStatPill(value: dueForServiceCount, label: "Due for Service", color: dueColor)
                        MaintenanceStatPill(value: workOrdersCount, label: "Work Orders", color: workOrderColor)
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)
                }
            }
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(Color.primary.opacity(0.06), lineWidth: 1)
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
    let trip: Trip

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
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 4) {
                Text(tripIDDisplay)
                    .font(.subheadline.weight(.semibold))
                Text(trip.driver.isEmpty ? "—" : trip.driver)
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
                Text(timeRemaining)
                    .font(.caption)
            }
            .foregroundStyle(.secondary)
        }
        .padding(14)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }
}

private struct SummaryCard: View {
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
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .clipped()
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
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
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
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

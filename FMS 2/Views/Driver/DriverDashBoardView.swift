import SwiftUI
import MapKit

// MARK: - Dark Theme Colors
private let dkBg = Color(red: 0.07, green: 0.07, blue: 0.09)
private let dkCard = Color(red: 0.13, green: 0.13, blue: 0.16)
private let dkBorder = Color.white.opacity(0.06)
private let dkText = Color.white
private let dkSecondary = Color.white.opacity(0.5)
private let dkAccent = Color.cyan

struct DriverDashBoardView: View {
    @ObservedObject var tripViewModel: TripViewModel
    @StateObject private var driverViewModel = DriverViewModel()
    @State private var isSettingsPresented = false
    @State private var showNavigationFullScreen = false

    @State private var previewRegion = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 28.6139, longitude: 77.2090),
        span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
    )

    private var currentTrip: Trip? {
        tripViewModel.trips.first(where: { $0.status == "Started" })
        ?? tripViewModel.trips.first(where: { $0.status == "Accepted" })
        ?? tripViewModel.trips.first(where: { $0.status == "Pending" })
    }

    private var tripStatusLabel: String {
        if tripViewModel.trips.contains(where: { $0.status == "Started" }) { return "Active" }
        if tripViewModel.trips.contains(where: { $0.status == "Accepted" }) { return "Pending" }
        return "None"
    }

    private var tripStatusColor: Color {
        switch tripStatusLabel {
        case "Active": return .green
        case "Pending": return .orange
        default: return .gray
        }
    }

    private var upcomingCount: String {
        let count = tripViewModel.trips.filter { $0.status == "Accepted" || $0.status == "Pending" }.count
        return "\(count)"
    }

    private var completedCount: String {
        let count = tripViewModel.trips.filter { $0.status == "Completed" }.count
        return "\(count)"
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    headerSection
                    statsSection
                    currentTripSection
                    routePreviewSection
                    Spacer(minLength: 120)
                }
            }
            .background(dkBg.ignoresSafeArea())
            .onAppear {
                tripViewModel.fetchTrips()
                driverViewModel.loadCurrentDriver()
                geocodePreviewMap()
            }
            .onChange(of: tripViewModel.trips) { _ in
                geocodePreviewMap()
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $isSettingsPresented) {
                DriverSettingView(viewModel: driverViewModel, driverName: driverViewModel.driver?.name ?? "Driver")
            }
            .fullScreenCover(isPresented: $showNavigationFullScreen) {
                DriverNavigationView(tripViewModel: tripViewModel)
            }
        }
    }

    // MARK: - Header
    private var headerSection: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Hello, \(driverViewModel.driver?.name ?? "Driver")")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(dkText)
                Text("Focus on routes, deliveries, and safety")
                    .font(.subheadline)
                    .foregroundColor(dkSecondary)
            }
            Spacer()
            Button(action: { isSettingsPresented.toggle() }) {
                Image(systemName: "person.crop.circle.fill")
                    .font(.system(size: 34))
                    .foregroundColor(dkAccent)
                    .background(Circle().fill(dkCard))
            }
            .padding(.top, 4)
        }
        .padding(.horizontal)
        .padding(.top, 10)
    }

    // MARK: - Stats Grid
    private var statsSection: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
            StatTile(title: "Assigned", value: "\(driverViewModel.driver?.vehicleType.count ?? 0)", subtitle: "Vehicle", icon: "box.truck.fill")
            StatTile(title: "Trip Status", value: tripStatusLabel, subtitle: "Current run", icon: "location.north.fill", accentColor: tripStatusColor)
            StatTile(title: "Upcoming", value: upcomingCount, subtitle: "Trips queued", icon: "mappin.and.ellipse")
            StatTile(title: "Completed", value: completedCount, subtitle: "Trips done", icon: "checkmark.circle.fill", accentColor: .green)
        }
        .padding(.horizontal)
    }

    // MARK: - Current Trip Card
    @ViewBuilder
    private var currentTripSection: some View {
        if let trip = currentTrip {
            CurrentTripCard(trip: trip)
                .padding(.horizontal)
        }
    }

    // MARK: - Route Preview
    private var routePreviewSection: some View {
        VStack(alignment: .leading, spacing: 15) {
            routePreviewHeader
            routePreviewMap
        }
    }

    private var routePreviewHeader: some View {
        HStack {
            Text("Route Preview")
                .font(.headline)
                .foregroundColor(dkText)
            Spacer()
            if currentTrip != nil {
                Text("Tap to Navigate →")
                    .font(.caption)
                    .foregroundColor(dkAccent)
            }
        }
        .padding(.horizontal)
    }

    private var routePreviewMap: some View {
        Button(action: {
            if currentTrip != nil { showNavigationFullScreen = true }
        }) {
            ZStack(alignment: .bottomTrailing) {
                Map(coordinateRegion: $previewRegion)
                    .frame(height: 220)
                    .cornerRadius(20)
                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(dkBorder, lineWidth: 1))
                    .disabled(true)
                    .colorScheme(.dark)

                routePreviewOverlay
            }
        }
        .buttonStyle(PlainButtonStyle())
        .padding(.horizontal)
    }

    @ViewBuilder
    private var routePreviewOverlay: some View {
        if let trip = currentTrip {
            HStack {
                Image(systemName: "box.truck.fill")
                    .foregroundColor(.white)
                    .padding(8)
                    .background(dkAccent)
                    .clipShape(Circle())

                let label = trip.status == "Started" ? "🟢 Active" : "🟡 \(trip.status)"
                Text(label)
                    .font(.caption).bold()
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(dkCard.opacity(0.9))
                    .clipShape(Capsule())
                    .foregroundColor(dkText)
            }
            .padding(10)
            .padding(.bottom, 40)
            .padding(.trailing, 70)

            Image(systemName: "arrow.up.right.circle.fill")
                .font(.system(size: 44))
                .foregroundColor(dkAccent)
                .shadow(color: dkAccent.opacity(0.4), radius: 10, y: 5)
                .padding(20)
                .padding(.bottom, 20)
        }
    }

    // MARK: - Geocode
    private func geocodePreviewMap() {
        guard let trip = currentTrip else { return }
        let geocoder = CLGeocoder()
        geocoder.geocodeAddressString(trip.startLocation) { placemarks, _ in
            if let loc = placemarks?.first?.location {
                DispatchQueue.main.async {
                    self.previewRegion = MKCoordinateRegion(
                        center: loc.coordinate,
                        span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
                    )
                }
            }
        }
    }
}

// MARK: - Current Trip Card (Dark)
private struct CurrentTripCard: View {
    let trip: Trip

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Current Trip")
                    .font(.headline)
                    .foregroundColor(dkText)
                Text("\(trip.startLocation) → \(trip.endLocation)")
                    .font(.subheadline)
                    .foregroundColor(dkSecondary)
                    .lineLimit(1)
            }
            HStack {
                statusBadge
                Spacer()
                vehicleBadge
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(dkCard)
        .cornerRadius(20)
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(dkBorder, lineWidth: 1))
        .shadow(color: .black.opacity(0.3), radius: 10, x: 0, y: 5)
    }

    private var statusBadge: some View {
        let isActive = trip.status == "Started"
        let color: Color = isActive ? .green : .orange
        let label = isActive ? "Active" : trip.status
        return HStack(spacing: 6) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(label).font(.caption).bold().foregroundColor(color)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(color.opacity(0.15))
        .clipShape(Capsule())
    }

    private var vehicleBadge: some View {
        Text(trip.vehicleType.rawValue)
            .font(.caption).bold()
            .foregroundColor(dkAccent)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(dkAccent.opacity(0.15))
            .clipShape(Capsule())
    }
}

// MARK: - StatTile (Dark)
struct StatTile: View {
    let title: String
    let value: String
    let subtitle: String
    let icon: String
    var accentColor: Color = .cyan

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title)
                    .font(.system(size: 14, weight: .regular))
                    .foregroundColor(dkSecondary)
                Spacer()
                Image(systemName: icon)
                    .foregroundColor(accentColor)
                    .font(.system(size: 16, weight: .semibold))
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(value)
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(dkText)
                Text(subtitle)
                    .font(.system(size: 12, weight: .regular))
                    .foregroundColor(dkSecondary)
                    .lineLimit(1)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(dkCard)
        .cornerRadius(20)
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(dkBorder, lineWidth: 1))
        .shadow(color: .black.opacity(0.2), radius: 8, x: 0, y: 4)
    }
}

#Preview {
    DriverDashBoardView(tripViewModel: TripViewModel())
        .preferredColorScheme(.dark)
}

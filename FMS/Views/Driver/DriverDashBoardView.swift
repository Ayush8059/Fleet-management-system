import SwiftUI
import MapKit
import CoreLocation
import FirebaseFirestore

// MARK: - Theme

private let dkBg = Color(red: 0.11, green: 0.11, blue: 0.12)
private let dkCard = Color(red: 0.16, green: 0.16, blue: 0.18) // Slightly lighter for contrast
private let dkBorder = Color.white.opacity(0.1)
private let dkText = Color.white
private let dkSecondary = Color.white.opacity(0.6)
private let dkAccent = Color(red: 0.10, green: 0.65, blue: 0.85)

private let ltBg = Color(uiColor: .systemGroupedBackground) // Native iOS light background
private let ltCard = Color.white
private let ltBorder = Color.black.opacity(0.08)
private let ltText = Color.black
private let ltSecondary = Color.black.opacity(0.6)

// MARK: - Dashboard View

struct DriverDashBoardView: View {
    @ObservedObject var tripViewModel: TripViewModel
    @Binding var selectedTab: DriverTab
    @StateObject private var driverViewModel = DriverViewModel()
    @StateObject private var vehicleViewModel = VehicleViewModel()
    
    @State private var isSettingsPresented = false
    @State private var showNavigationFullScreen = false
    @State private var showNewTripAlert = false
    @State private var showSOSAlert = false          // incoming SOS (admin side)
    @State private var showSOSConfirm = false        // button confirm (driver side)
    
    @Environment(\.colorScheme) var scheme
    
    // ✅ Adaptive Colors
    private var bg: Color { scheme == .dark ? dkBg : ltBg }
    private var card: Color { scheme == .dark ? dkCard : ltCard }
    private var border: Color { scheme == .dark ? dkBorder : ltBorder }
    private var text: Color { scheme == .dark ? dkText : ltText }
    private var secondary: Color { scheme == .dark ? dkSecondary : ltSecondary }
    private var accent: Color { dkAccent }
    
    @State private var previewRegion = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 28.6139, longitude: 77.2090),
        span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
    )
    
    private var currentTrip: Trip? {
        tripViewModel.trips.first(where: { $0.status == "Started" })
        ?? tripViewModel.trips.first(where: { $0.status == "Accepted" })
        ?? tripViewModel.trips.first(where: { $0.status == "ready_for_start" })
        ?? tripViewModel.trips.first(where: { $0.status == "pending_manager_approval" })
        ?? tripViewModel.trips.first(where: { $0.status == "awaiting_preinspection" })
        ?? tripViewModel.trips.first(where: { $0.status == "pending_driver_ack" })
        ?? tripViewModel.trips.first(where: { $0.status == "Pending" })
        ?? tripViewModel.trips.first(where: { $0.status == "inspection_failed" })
    }
    
    private var tripStatusLabel: String {
        guard let status = currentTrip?.status else { return "None" }
        switch status {
        case "Started": return "Active"
        case "Accepted": return "Accepted"
        case "ready_for_start": return "Ready"
        case "awaiting_preinspection", "awaiting_inspection": return "Inspecting"
        case "pending_manager_approval": return "Manager Approval"
        case "pending_driver_ack": return "New Request"
        case "inspection_failed": return "Failed"
        case "Pending": return "Pending"
        default: return status
        }
    }
    
    private var assignedVehicleName: String {
        guard let vehicleIDStr = currentTrip?.vehicleID else { return "None" }
        if let vehicle = vehicleViewModel.vehicles.first(where: { $0.id.uuidString == vehicleIDStr }) {
            return vehicle.vehicleName
        }
        return vehicleIDStr
    }
    
    private var tripStatusColor: Color {
        switch tripStatusLabel {
        case "Active", "Ready": return .green
        case "Accepted": return .cyan
        case "Inspecting", "Pending": return .orange
        case "New Request": return .blue
        case "Failed": return .red
        default: return .gray
        }
    }
    
    private var upcomingCount: String {
        "\(tripViewModel.trips.filter { ["Accepted", "Pending", "awaiting_inspection"].contains($0.status) }.count)"
    }
    
    private var completedCount: String {
        "\(tripViewModel.trips.filter { $0.status == "Completed" }.count)"
    }
    
    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 24) {
                    
                    headerSection
                    statsSection
                    currentTripSection
                    routePreviewSection
                    
                    Spacer(minLength: 120)
                }
                .padding(.top, 10)
            }
            .background(bg.ignoresSafeArea())
            .navigationBarHidden(true)
            .onAppear {
                driverViewModel.loadCurrentDriver()
                geocodePreviewMap()
                listenForSOS()
            }
            .onChange(of: tripViewModel.trips) { _ in
                geocodePreviewMap()
                if tripViewModel.trips.contains(where: { $0.status == "pending_driver_ack" || $0.status == "ready_for_start" }) {
                    showNewTripAlert = true
                } else {
                    showNewTripAlert = false
                }
            }
            .sheet(isPresented: $isSettingsPresented) {
                DriverSettingView(
                    viewModel: driverViewModel,
                    driverName: driverViewModel.driver?.name ?? "Driver"
                )
            }
            .alert("🚚 New Trip Assigned!", isPresented: $showNewTripAlert) {
                Button("View Trip") {
                    selectedTab = .navigation
                }
                Button("Dismiss", role: .cancel) {}
            }
            .fullScreenCover(isPresented: $showNavigationFullScreen) {
                DriverNavigationView(tripViewModel: tripViewModel)
            }
        }
        .alert("🚨 SOS EMERGENCY!", isPresented: $showSOSAlert) {
            Button("View Now") {
                selectedTab = .navigation
            }
            Button("Dismiss", role: .cancel) {}
        } message: {
            Text("A driver has triggered an SOS alert!")
        }
        .alert("Confirm SOS", isPresented: $showSOSConfirm) {
            Button("Cancel", role: .cancel) {}
            Button("Send SOS", role: .destructive) {
                triggerSOS()
            }
        } message: {
            Text("Are you sure you want to send emergency alert?")
        }
    }
    
    // MARK: - Header
    
    
    private func listenForSOS() {
        let db = Firestore.firestore()
        
        db.collection("notifications")
            .whereField("type", isEqualTo: "SOS")
            .addSnapshotListener { snapshot, error in
                guard let docs = snapshot?.documents else { return }
                
                if !docs.isEmpty {
                    showSOSAlert = true
                }
            }
    }
    private var headerSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 6) {
                Text(Date.now.formatted(date: .abbreviated, time: .omitted).uppercased())
                    .font(.caption.weight(.bold))
                    .foregroundColor(accent)
                
                Text("Hello, \(driverViewModel.driver?.name ?? "Driver")")
                    .font(.system(.title, design: .rounded).weight(.bold))
                    .foregroundColor(text)
                
                Text("Focus on routes, deliveries, and safety")
                    .font(.subheadline)
                    .foregroundColor(secondary)
            }
            
            Spacer()
            
            Button {
                isSettingsPresented.toggle()
            } label: {
                Image(systemName: "person.crop.circle.fill")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 44, height: 44)
                    .foregroundColor(accent)
                    .background(Circle().fill(card).shadow(color: .black.opacity(0.1), radius: 5, x: 0, y: 2))
            }
        }
        .padding(.horizontal, 20)
    }
    
    // MARK: - Stats
    
    private var statsSection: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
            StatTile(title: "Assigned", value: assignedVehicleName, subtitle: "Vehicle", icon: "box.truck.fill", accentColor: accent, cardColor: card, borderColor: border, textColor: text, secondaryColor: secondary)
            StatTile(title: "Status", value: tripStatusLabel, subtitle: "Current run", icon: "location.north.circle.fill", accentColor: accent, cardColor: card, borderColor: border, textColor: text, secondaryColor: secondary)
            StatTile(title: "Upcoming", value: upcomingCount, subtitle: "Trips queued", icon: "calendar.badge.clock", accentColor: accent, cardColor: card, borderColor: border, textColor: text, secondaryColor: secondary)
            StatTile(title: "Completed", value: completedCount, subtitle: "Trips done", icon: "checkmark.seal.fill", accentColor: accent, cardColor: card, borderColor: border, textColor: text, secondaryColor: secondary)
        }
        .padding(.horizontal, 20)
    }
    
    // MARK: - Current Trip
    @ViewBuilder
    private var currentTripSection: some View {
        if let trip = currentTrip {
            VStack(alignment: .leading, spacing: 12) {
                Text("Current Trip")
                    .font(.headline)
                    .foregroundColor(text)
                    .padding(.horizontal, 20)
                
                CurrentTripCard(trip: trip, border: border, text: text, secondary: secondary, accent: accent, cardColor: card)
                    .padding(.horizontal, 20)
            }
        }
    }
    
    // MARK: - Map Preview + SOS
    private var routePreviewSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            
            // Title
            Text("Route Preview")
                .font(.headline)
                .foregroundColor(text)
                .padding(.horizontal, 20)
            
            // MAP CARD
            ZStack(alignment: .bottom) {
                Map(coordinateRegion: $previewRegion)
                    .frame(height: 240)
                    .cornerRadius(24)
                    .overlay(
                        RoundedRectangle(cornerRadius: 24)
                            .stroke(border, lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 5)
                
                // Navigation Button
                Button {
                    selectedTab = .navigation
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "location.north.fill")
                        Text("Jump to Navigation")
                            .font(.headline.weight(.bold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        LinearGradient(
                            colors: [accent, accent.opacity(0.8)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .foregroundColor(.white)
                    .cornerRadius(16)
                    .shadow(color: accent.opacity(0.3), radius: 8, x: 0, y: 4)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            }
            .padding(.horizontal, 20)
            
            // 🚨 SOS BUTTON (NEW)
            Button {
                showSOSConfirm = true
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "exclamationmark.triangle.fill")
                    Text("SOS Emergency")
                        .font(.headline)
                        .fontWeight(.bold)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.red)
                .foregroundColor(.white)
                .cornerRadius(18)
                .shadow(color: .red.opacity(0.4), radius: 10)
            }
            .padding(.horizontal, 20)
        }
    }
    
    private func geocodePreviewMap() {
        guard let trip = currentTrip else { return }
        let geocoder = CLGeocoder()
        geocoder.geocodeAddressString(trip.startLocation) { placemarks, error in
            if let coord = placemarks?.first?.location?.coordinate {
                DispatchQueue.main.async {
                    self.previewRegion = MKCoordinateRegion(
                        center: coord,
                        span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
                    )
                }
            }
        }
    }
    
    private func triggerSOS() {
        guard let trip = currentTrip else {
            print("❌ No active trip")
            return
        }
        
        let db = Firestore.firestore()
        
        let sosData: [String: Any] = [
            "type": "SOS",
            "title": "🚨 SOS ALERT",
            "message": "Driver \(trip.driver) triggered emergency!",
            "recipientRole": "admin",
            "recipientID": "all",
            "relatedID": trip.id.uuidString,
            "createdAt": Timestamp(date: Date())
        ]
        
        db.collection("notifications").addDocument(data: sosData) { error in
            if let error = error {
                print("❌ Error sending SOS:", error.localizedDescription)
            } else {
                print("🚨 SOS Triggered Successfully")
            }
        }
    }
    
    // MARK: - Current Trip Card
    
    private struct CurrentTripCard: View {
        let trip: Trip
        let border: Color
        let text: Color
        let secondary: Color
        let accent: Color
        let cardColor: Color
        
        var body: some View {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .top, spacing: 16) {
                    // Vertical Timeline visual
                    VStack(spacing: 4) {
                        Image(systemName: "circle.circle.fill")
                            .font(.system(size: 16))
                            .foregroundColor(accent)
                            .background(Circle().fill(cardColor))
                        
                        Rectangle()
                            .fill(border)
                            .frame(width: 2, height: 30)
                        
                        Image(systemName: "mappin.circle.fill")
                            .font(.system(size: 18))
                            .foregroundColor(.red)
                            .background(Circle().fill(cardColor))
                    }
                    .padding(.top, 2)
                    
                    // Locations
                    VStack(alignment: .leading, spacing: 22) {
                        Text(trip.startLocation)
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(text)
                            .lineLimit(1)
                        
                        Text(trip.endLocation)
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(text)
                            .lineLimit(1)
                    }
                }
                
                Divider()
                    .background(border)
                
                // Status and Vehicle Footer
                HStack {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(Color.green)
                            .frame(width: 8, height: 8)
                        Text(trip.status.uppercased())
                            .font(.caption.bold())
                            .foregroundColor(.green)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.green.opacity(0.15), in: Capsule())
                    
                    Spacer()
                    
                    HStack(spacing: 4) {
                        Image(systemName: "car.fill")
                            .font(.caption)
                        Text(trip.vehicleType.rawValue)
                            .font(.subheadline.weight(.bold))
                    }
                    .foregroundColor(accent)
                }
            }
            .padding(20)
            .background(cardColor, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(border, lineWidth: 1))
            .shadow(color: .black.opacity(0.04), radius: 8, x: 0, y: 4)
        }
    }
    
    // MARK: - Stat Tile
    
    struct StatTile: View {
        let title: String
        let value: String
        let subtitle: String
        let icon: String
        var accentColor: Color
        var cardColor: Color
        var borderColor: Color
        var textColor: Color
        var secondaryColor: Color
        
        var body: some View {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .top) {
                    Text(title)
                        .font(.subheadline)
                        .foregroundColor(secondaryColor)
                    
                    Spacer()
                    
                    Image(systemName: icon)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(accentColor)
                        .padding(8)
                        .background(Color.secondary.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(value)
                        .font(.system(.title2, design: .rounded).weight(.semibold))
                        .foregroundColor(textColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundColor(secondaryColor)
                }
            }
            .padding(16)
            .background(cardColor, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(borderColor, lineWidth: 1))
            .shadow(color: .black.opacity(0.03), radius: 5, x: 0, y: 3)
        }
    }
}

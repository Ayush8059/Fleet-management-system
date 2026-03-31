//
//  MainTabView.swift
//  FMS
//
//  Created by Krish Kumar on 18/03/26.
//


import SwiftUI
import FirebaseAuth
import FirebaseFirestore

struct MainTabView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @State private var selectedTab: FleetTab = .dashboard
    
    // Navigation Paths for each tab (to allow popping to root)
    @State private var dashboardPath = NavigationPath()
    @State private var tripsPath = NavigationPath()
    @State private var vehiclesPath = NavigationPath()
    @State private var staffPath = NavigationPath()

    // Root IDs to force reset navigation more reliably
    @State private var dashboardId = UUID()
    @State private var tripsId = UUID()
    @State private var vehiclesId = UUID()
    @State private var staffId = UUID()
    @AppStorage("selectedTheme") private var selectedTheme = "System"

    private var colorScheme: ColorScheme? {
        switch selectedTheme {
        case "Light": return .light
        case "Dark": return .dark
        default: return nil // System
        }
    }

    var body: some View {
        TabView(selection: Binding(
            get: { selectedTab },
            set: { newValue in
                // If switching back to a tab, reset its path *and* root ID to force-pop to root view reliably
                if newValue == .dashboard { dashboardPath = NavigationPath(); dashboardId = UUID() }
                if newValue == .trips { tripsPath = NavigationPath(); tripsId = UUID() }
                if newValue == .vehicles { vehiclesPath = NavigationPath(); vehiclesId = UUID() }
                if newValue == .staff { staffPath = NavigationPath(); staffId = UUID() }
                
                selectedTab = newValue
            }
        )) {

            NavigationStack(path: $dashboardPath) {
                FleetManagerDashboard()
                    .environmentObject(authVM)
            }
            .id(dashboardId)
            .tabItem { Label("Dashboard", systemImage: "house.fill") }
            .tag(FleetTab.dashboard)

            NavigationStack(path: $tripsPath) {
                TripListView()
            }
            .id(tripsId)
            .tabItem { Label("Trips", systemImage: "map.fill") }
            .tag(FleetTab.trips)

            NavigationStack(path: $vehiclesPath) {
                VehicleListView()
            }
            .id(vehiclesId)
            .tabItem { Label("Vehicles", systemImage: "car.fill") }
            .tag(FleetTab.vehicles)

            NavigationStack(path: $staffPath) {
                StaffListView()
            }
            .id(staffId)
            .tabItem { Label("Staff", systemImage: "person.2.fill") }
            .tag(FleetTab.staff)

            FleetProfileView()
                .environmentObject(authVM)
                .tabItem { Label("Profile", systemImage: "person.crop.circle") }
                .tag(FleetTab.profile)
        }
        .tint(Color(red: 0.10, green: 0.65, blue: 0.85))
        .toolbarBackground(.ultraThinMaterial, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        .animation(.easeInOut(duration: 0.2), value: selectedTab)
        .preferredColorScheme(colorScheme)
    }
}

// MARK: - Tab Identifiers

private enum FleetTab: Hashable {
    case dashboard, trips, vehicles, staff, profile
}

// MARK: - Profile View

struct FleetProfileView: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject var authVM: AuthViewModel
    @StateObject private var vehicleViewModel = VehicleViewModel()
    @StateObject private var driverViewModel = DriverViewModel()

    @State private var maintenanceStaffCount = 0
    @State private var joinedDate: String = "—"
    @State private var profileName: String = "Loading..."

    // Persisted locally    // MARK: - AppStorage for Preferences (Cross-device sync enabled)
    @AppStorage("tripNotifications") private var tripNotifications = true
    @AppStorage("maintenanceNotifications") private var maintenanceNotifications = true
    @AppStorage("selectedTheme") private var selectedTheme = "System"
    @AppStorage("is2FAEnabled") private var is2FAEnabled = false

    private let accent = Color(red: 0.10, green: 0.65, blue: 0.85)

    private var totalVehicles: Int {
        vehicleViewModel.vehicles.count
    }

    private var totalStaff: Int {
        driverViewModel.drivers.count + maintenanceStaffCount
    }

    var body: some View {
        List {
            Section {
                HStack {
                    Image(systemName: "person.crop.circle.fill")
                        .font(.system(size: 50))
                        .foregroundStyle(accent)

                    VStack(alignment: .leading) {
                        Text(profileName)
                            .font(.headline)
                        Text(Auth.auth().currentUser?.email ?? "fleetmanager@email.com")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 8)
            }

            Section("Account Info") {
                HStack {
                    Text("Role")
                    Spacer()
                    Text("Fleet Manager")
                        .foregroundStyle(.secondary)
                }

                HStack {
                    Text("Joined")
                    Spacer()
                    Text(joinedDate)
                        .foregroundStyle(.secondary)
                }
            }

            Section("Account") {
                NavigationLink("Edit Profile") {
                    EditProfileView()
                }
            }

            Section("Security") {
                NavigationLink("Change Password") {
                    ChangePasswordView()
                }
            }

            Section("Notifications") {
                Toggle("Trip Updates", isOn: $tripNotifications)
                    .onChange(of: tripNotifications) { _, _ in savePreferences() }
                Toggle("Maintenance Alerts", isOn: $maintenanceNotifications)
                    .onChange(of: maintenanceNotifications) { _, _ in savePreferences() }
            }

            Section("Fleet Summary") {
                HStack {
                    Text("Vehicles")
                    Spacer()
                    Text("\(totalVehicles)")
                        .foregroundStyle(.secondary)
                }

                HStack {
                    Text("Staff")
                    Spacer()
                    Text("\(totalStaff)")
                        .foregroundStyle(.secondary)
                }
            }

            Section("App Settings") {
                Picker("Theme", selection: $selectedTheme) {
                    Text("System").tag("System")
                    Text("Light").tag("Light")
                    Text("Dark").tag("Dark")
                }
                .onChange(of: selectedTheme) { _, _ in savePreferences() }
            }

            Section {
                Button(role: .destructive) {
                    authVM.logout()
                } label: {
                    Text("Log Out")
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(AppColors.screenBackground(for: colorScheme).ignoresSafeArea())
        .navigationTitle("Profile")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            vehicleViewModel.fetchVehicles()
            driverViewModel.fetchDrivers()
            fetchMaintenanceStaffCount()
            fetchJoinedDate()
            fetchProfileName()
            loadPreferences()
        }
    }

    // MARK: - Firestore Helpers

    private func fetchMaintenanceStaffCount() {
        Firestore.firestore().collection("maintenance").getDocuments { snapshot, _ in
            DispatchQueue.main.async {
                maintenanceStaffCount = snapshot?.documents.count ?? 0
            }
        }
    }

    private func fetchJoinedDate() {
        guard let uid = Auth.auth().currentUser?.uid else { return }

        Firestore.firestore().collection("users").document(uid).getDocument { snapshot, _ in
            guard let data = snapshot?.data() else { return }

            if let timestamp = data["createdAt"] as? Timestamp {
                let date = timestamp.dateValue()
                let formatter = DateFormatter()
                formatter.dateFormat = "MMM yyyy"
                DispatchQueue.main.async {
                    self.joinedDate = formatter.string(from: date)
                }
            }
        }
    }

    private func fetchProfileName() {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        Firestore.firestore().collection("users").document(uid).getDocument { snapshot, _ in
            if let data = snapshot?.data(), let name = data["name"] as? String, !name.isEmpty {
                DispatchQueue.main.async { self.profileName = name }
            } else {
                DispatchQueue.main.async { self.profileName = "Fleet Manager" }
            }
        }
    }

    /// Save notification + theme preferences to Firestore for cross-device sync
    private func savePreferences() {
        guard let uid = Auth.auth().currentUser?.uid else { return }

        let prefs: [String: Any] = [
            "tripNotifications": tripNotifications,
            "maintenanceNotifications": maintenanceNotifications,
            "selectedTheme": selectedTheme,
            "is2FAEnabled": is2FAEnabled
        ]

        Firestore.firestore().collection("userPreferences").document(uid).setData(prefs, merge: true) { error in
            if error != nil {
                // print("❌ Error saving preferences: \(error.localizedDescription)")
            } else {
                // print("✅ Preferences saved")
            }
        }
    }

    /// Load preferences from Firestore (cross-device sync)
    private func loadPreferences() {
        guard let uid = Auth.auth().currentUser?.uid else { return }

        Firestore.firestore().collection("userPreferences").document(uid).getDocument { snapshot, _ in
            guard let data = snapshot?.data() else { return }

            DispatchQueue.main.async {
                if let trip = data["tripNotifications"] as? Bool {
                    self.tripNotifications = trip
                }
                if let maint = data["maintenanceNotifications"] as? Bool {
                    self.maintenanceNotifications = maint
                }
                if let theme = data["selectedTheme"] as? String {
                    self.selectedTheme = theme
                }
                if let is2FA = data["is2FAEnabled"] as? Bool {
                    self.is2FAEnabled = is2FA
                }
            }
        }
    }
}

private struct ProfilePlaceholderView: View {
    let title: String

    var body: some View {
        List {
            Section {
                Text("\(title) coming soon")
                    .foregroundStyle(.secondary)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}


// MARK: - Preview

struct MainTabView_Previews: PreviewProvider {
    static var previews: some View {
        MainTabView()
    }
}

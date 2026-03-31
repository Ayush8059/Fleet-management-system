import SwiftUI

struct DriverTabView: View {
    
    @StateObject private var tripViewModel = TripViewModel()
    @StateObject private var driverViewModel = DriverViewModel()
    @State private var selectedTab: DriverTab = .dashboard

    var body: some View {
        TabView(selection: $selectedTab) {

            // ── Dashboard ──
            NavigationStack {
                DriverDashBoardView(tripViewModel: tripViewModel, selectedTab: $selectedTab)
            }
            .tabItem {
                Label("Dashboard", systemImage: "house")
            }
            .tag(DriverTab.dashboard)

            // ── Trips ──
            NavigationStack {
                DriverTripsView(tripViewModel: tripViewModel)
            }
            .tabItem {
                Label("Trips", systemImage: "list.clipboard")
            }
            .tag(DriverTab.trips)

            // ── Navigation ──
            NavigationStack {
                DriverNavigationView(tripViewModel: tripViewModel)
            }
            .tabItem {
                Label("Navigation", systemImage: "location.north")
            }
            .tag(DriverTab.navigation)

            // ── Maintenance ──
            NavigationStack {
                DriverMaintenanceView(tripViewModel: tripViewModel)
            }
            .tabItem {
                Label("Requests", systemImage: "wrench")
            }
            .tag(DriverTab.maintenance)

            // ── Profile ──
            NavigationStack {
                DriverSettingView(
                    viewModel: driverViewModel,
                    driverName: driverViewModel.driver?.name ?? "Driver"
                )
            }
            .tabItem {
                Label("Profile", systemImage: "person.crop.circle.fill")
            }
            .tag(DriverTab.profile)
        }
        .tint(Color(red: 0.10, green: 0.65, blue: 0.85)) // unified active color
        .toolbarBackground(.ultraThinMaterial, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        .navigationBarBackButtonHidden(true)
    }
}

// MARK: - Tab Enum

enum DriverTab: Hashable {
    case dashboard
    case trips
    case navigation
    case maintenance
    case profile
}

// MARK: - Preview

#Preview {
    DriverTabView()
}

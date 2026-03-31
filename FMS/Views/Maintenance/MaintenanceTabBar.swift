//
//  MaintenanceTabBar.swift
//  FMS
//
//  Created by Kanishq Mehta on 21/02/25.
//

import SwiftUI

struct MaintenanceTabBar: View {
    @EnvironmentObject var authVM: AuthViewModel
    @State private var selectedTab: MaintenanceTab = .dashboard
    @AppStorage("selectedTheme") private var selectedTheme = "System"

    private var preferredScheme: ColorScheme? {
        switch selectedTheme {
        case "Light": return .light
        case "Dark": return .dark
        default: return nil
        }
    }

    var body: some View {
        TabView(selection: $selectedTab) {

            // ── Dashboard Tab ──
            NavigationStack {
                MaintenanceDashBoardView()
            }
            .tabItem {
                Label("Dashboard", systemImage: "house.fill")
            }
            .tag(MaintenanceTab.dashboard)

            // ── Scheduled Tab ──
            NavigationStack {
                ScheduledMaintenanceView()
            }
            .tabItem {
                Label("Scheduled", systemImage: "calendar.badge.clock")
            }
            .tag(MaintenanceTab.scheduled)

            // ── Maintenance/Work Orders Tab ──
            NavigationStack {
                MyWorkOrdersView()
            }
            .tabItem {
                Label("Maintenance", systemImage: "wrench.and.screwdriver.fill")
            }
            .tag(MaintenanceTab.maintenance)

            // ── Profile Tab ──
            NavigationStack {
                MaintenanceProfileView()
                    .environmentObject(authVM)
            }
            .tabItem {
                Label("Profile", systemImage: "person.crop.circle")
            }
            .tag(MaintenanceTab.profile)
        }
        .tint(MaintenanceTheme.tealAccent)
        .toolbarBackground(.ultraThinMaterial, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        .navigationBarBackButtonHidden(true)
        .preferredColorScheme(preferredScheme)
    }
}

// MARK: - Tab Identifiers

private enum MaintenanceTab: Hashable {
    case dashboard, scheduled, maintenance, profile
}

#Preview {
    MaintenanceTabBar()
        .environmentObject(AuthViewModel())
}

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

// MARK: - Profile View

struct MaintenanceProfileView: View {
    @EnvironmentObject var authVM: AuthViewModel
    private let accent = Color(red: 0.10, green: 0.65, blue: 0.85)

    var body: some View {
        ScrollView {
            VStack(spacing: 32) {
                // Avatar
                Image(systemName: "person.crop.circle.fill")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 100, height: 100)
                    .foregroundStyle(accent)
                    .padding(.top, 40)

                // Identity info
                VStack(spacing: 8) {
                    Text(authVM.userName.isEmpty ? "Maintenance Staff" : authVM.userName)
                        .font(.title2.weight(.bold))
                    Text(authVM.userRole.capitalized)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Divider().padding(.horizontal, 40)

                // Profile Actions
                VStack(spacing: 16) {
                    Button {
                        authVM.logout()
                    } label: {
                        HStack {
                            Image(systemName: "rectangle.portrait.and.arrow.right")
                            Text("Logout")
                        }
                        .font(.headline)
                        .foregroundStyle(.red)
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(Color.red.opacity(0.15), lineWidth: 1)
                        )
                    }
                }
                .padding(.horizontal, 24)
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Profile")
    }
}
#Preview {
        MaintenanceTabBar()
}

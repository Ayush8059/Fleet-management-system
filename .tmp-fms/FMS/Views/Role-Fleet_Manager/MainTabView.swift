//
//  MainTabView.swift
//  FMS
//
//  Created by Kanishq Mehta on 16/02/25.
//


import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @State private var selectedTab: FleetTab = .dashboard

    var body: some View {
        TabView(selection: $selectedTab) {

            NavigationStack { FleetManagerDashboard() }
                .tabItem { Label("Dashboard", systemImage: "house.fill") }
                .tag(FleetTab.dashboard)

            NavigationStack { TripListView() }
                .tabItem { Label("Trips", systemImage: "map.fill") }
                .tag(FleetTab.trips)

            NavigationStack { VehicleListView() }
                .tabItem { Label("Vehicles", systemImage: "car.fill") }
                .tag(FleetTab.vehicles)

            NavigationStack { DriverListView() }
                .tabItem { Label("Drivers", systemImage: "person.2.fill") }
                .tag(FleetTab.drivers)

            NavigationStack { FleetProfileView().environmentObject(authVM) }
                .tabItem { Label("Profile", systemImage: "person.crop.circle") }
                .tag(FleetTab.profile)
        }
        .tint(Color(red: 0.10, green: 0.65, blue: 0.85))
        .toolbarBackground(.ultraThinMaterial, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        .animation(.easeInOut(duration: 0.2), value: selectedTab)
    }
}

// MARK: - Tab Identifiers

private enum FleetTab: Hashable {
    case dashboard, trips, vehicles, drivers, profile
}

// MARK: - Profile View

struct FleetProfileView: View {
    @EnvironmentObject var authVM: AuthViewModel

    private let accent = Color(red: 0.10, green: 0.65, blue: 0.85)

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Avatar
                Image(systemName: "person.crop.circle.fill")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 90, height: 90)
                    .foregroundStyle(accent)
                    .padding(.top, 32)

                // Identity
                VStack(spacing: 4) {
                    Text("Fleet Manager")
                        .font(.title2.weight(.semibold))
                    Text(authVM.userRole.capitalized)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Divider().padding(.horizontal, 24)

                // Actions
                VStack(spacing: 12) {
                    NavigationLink(destination: MaintenanceRequest()) {
                        Label("Maintenance Request", systemImage: "wrench.and.screwdriver")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(accent, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }

                    Button {
                        authVM.logout()
                    } label: {
                        Label("Log Out", systemImage: "rectangle.portrait.and.arrow.right")
                            .font(.headline)
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(Color(.systemBackground),
                                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(Color.red.opacity(0.3), lineWidth: 1)
                            )
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 32)
            }
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .navigationTitle("Profile")
        .navigationBarTitleDisplayMode(.large)
    }
}


// MARK: - Preview

struct MainTabView_Previews: PreviewProvider {
    static var previews: some View {
        MainTabView()
    }
}

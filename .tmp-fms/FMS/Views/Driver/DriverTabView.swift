import SwiftUI

// MARK: - Driver Tab Bar View (Dark)

private let dkTabBg = Color(red: 0.10, green: 0.10, blue: 0.12)
private let dkTabAccent = Color.cyan

struct DriverTabView: View {
    @State private var selectedTab = 0
    @StateObject private var tripViewModel = TripViewModel()

    var body: some View {
        ZStack(alignment: .bottom) {
            // ── Tab Content ─────────────────────────────────
            Group {
                switch selectedTab {
                case 0: DriverDashBoardView(tripViewModel: tripViewModel)
                case 1: DriverTripsView(tripViewModel: tripViewModel)
                case 2: DriverNavigationView(tripViewModel: tripViewModel)
                case 3: DriverFuelLogView()
                case 4: DriverProfileView()
                default: DriverDashBoardView(tripViewModel: tripViewModel)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // ── Floating Tab Bar (Dark Glass) ──────────────
            HStack(spacing: 0) {
                DriverTabBarItem(icon: "house.fill", title: "Dashboard", isSelected: selectedTab == 0) { selectedTab = 0 }
                Spacer()
                DriverTabBarItem(icon: "list.clipboard.fill", title: "My Trips", isSelected: selectedTab == 1) { selectedTab = 1 }
                Spacer()
                DriverTabBarItem(icon: "location.north.fill", title: "Navigation", isSelected: selectedTab == 2) { selectedTab = 2 }
                Spacer()
                DriverTabBarItem(icon: "fuelpump.fill", title: "Fuel Log", isSelected: selectedTab == 3) { selectedTab = 3 }
                Spacer()
                DriverTabBarItem(icon: "person.fill", title: "Profile", isSelected: selectedTab == 4) { selectedTab = 4 }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(dkTabBg.opacity(0.92))
            .background(.ultraThinMaterial)
            .clipShape(Capsule())
            .overlay(Capsule().stroke(Color.white.opacity(0.06), lineWidth: 1))
            .shadow(color: .black.opacity(0.4), radius: 20, x: 0, y: 10)
            .padding(.horizontal, 10)
            .padding(.bottom, 20)
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .navigationBarBackButtonHidden(true)
    }
}

// MARK: - Driver Tab Bar Item (Dark)

private struct DriverTabBarItem: View {
    let icon: String
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: isSelected ? .bold : .medium))
                    .frame(width: 44, height: 32)
                    .background(isSelected ? dkTabAccent.opacity(0.2) : Color.clear)
                    .clipShape(Capsule())

                Text(title)
                    .font(.system(size: 10, weight: isSelected ? .bold : .medium))
            }
            .foregroundStyle(isSelected ? dkTabAccent : Color.white.opacity(0.45))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    DriverTabView()
        .preferredColorScheme(.dark)
}

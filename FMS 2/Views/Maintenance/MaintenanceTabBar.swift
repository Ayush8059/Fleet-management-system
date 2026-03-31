//
//  MaintenanceTabBar.swift
//  FMS
//
//  Created by Kanishq Mehta on 21/02/25.
//

import SwiftUI

struct MaintenanceTabBar: View {
    @State private var selectedTab = 0
    
    var body: some View {
        ZStack(alignment: .bottom) {
            
            // ── Tab Content ───────────────────────────────────────────
            Group {
                switch selectedTab {
                case 0: MaintenanceDashBoardView()
                case 1: ScheduledMaintenanceView()
                case 2: MyWorkOrdersView()
                default: MaintenanceDashBoardView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            
            // ── Floating Tab Bar ──────────────────────────────────────
            HStack(spacing: 0) {
                TabBarItem(
                    icon: "house.fill",
                    title: "Dashboard",
                    isSelected: selectedTab == 0
                ) { selectedTab = 0 }
                
                Spacer()
                
                TabBarItem(
                    icon: "calendar.badge.clock",
                    title: "Scheduled",
                    isSelected: selectedTab == 1
                ) { selectedTab = 1 }
                
                Spacer()
                
                TabBarItem(
                    icon: "wrench.and.screwdriver.fill",
                    title: "Work Orders",
                    isSelected: selectedTab == 2
                ) { selectedTab = 2 }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background(
                Capsule()
                    .fill(.ultraThinMaterial)
                    .environment(\.colorScheme, .dark) // Force dark material for better contrast if needed
            )
            .clipShape(Capsule())
            .shadow(color: .black.opacity(0.25), radius: 20, x: 0, y: 10)
            .shadow(color: MaintenanceTheme.tealAccent.opacity(0.1), radius: 10, x: 0, y: 5)
            .overlay(
                Capsule()
                    .stroke(.white.opacity(0.2), lineWidth: 0.5)
            )
            .padding(.horizontal, 20)
            .padding(.bottom, 16)
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .navigationBarBackButtonHidden(true)
    }
}

// MARK: - Tab Bar Item

private struct TabBarItem: View {
    let icon: String
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: isSelected ? .bold : .medium))
                
                Text(title)
                    .font(.system(size: 11, weight: isSelected ? .bold : .medium))
            }
            .foregroundStyle(isSelected ? MaintenanceTheme.tealAccent : .primary)
            .padding(.vertical, 10)
            .padding(.horizontal, 16)
            .background(
                ZStack {
                    if isSelected {
                        Capsule()
                            .fill(.regularMaterial)
                            .environment(\.colorScheme, .dark)
                            .overlay(
                                Capsule()
                                    .stroke(.white.opacity(0.15), lineWidth: 0.5)
                            )
                    }
                }
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    MaintenanceTabBar()
}


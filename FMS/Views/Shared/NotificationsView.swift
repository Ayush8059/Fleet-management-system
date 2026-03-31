//
//  NotificationsView.swift
//  FMS
//
//  Unified notification center view for all user roles.
//

import SwiftUI

struct NotificationsView: View {
    @StateObject private var viewModel = NotificationViewModel()
    let userRole: String
    let userID: String
    
    private let accent = Color(red: 0.10, green: 0.65, blue: 0.85)
    
    @State private var selectedFilter: NotificationCategoryFilter = .all
    
    enum NotificationCategoryFilter: String, CaseIterable {
        case all = "All"
        case trips = "Trips"
        case maintenance = "Maintenance"
        case alerts = "Alerts"
    }
    
    private func getCategory(for type: NotificationType) -> NotificationCategoryFilter {
        switch type {
        case .tripRejected, .tripDelayed, .newTripAssigned:
            return .trips
        case .maintenanceRejected, .maintenanceCompleted, .vehicleBreakdownReport, .newWorkOrderAssigned, .newInspectionAssigned:
            return .maintenance
        case .inspectionDueAlert, .geofenceViolation:
            return .alerts
        case .emergency:
            return .alerts
        }
    }
    
    private var filteredNotifications: [NotificationItem] {
        if selectedFilter == .all { return viewModel.notifications }
        return viewModel.notifications.filter { getCategory(for: $0.type) == selectedFilter }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            Picker("Filter", selection: $selectedFilter) {
                ForEach(NotificationCategoryFilter.allCases, id: \.self) { filter in
                    Text(filter.rawValue).tag(filter)
                }
            }
            .pickerStyle(.segmented)
            .padding()
            
            List {
                if filteredNotifications.isEmpty {
                    Section {
                        VStack(spacing: 16) {
                            Image(systemName: "bell.slash")
                                .font(.system(size: 48))
                                .foregroundStyle(.secondary)
                            Text("No Notifications")
                                .font(.headline)
                                .foregroundStyle(.secondary)
                            Text("You're all caught up!")
                                .font(.subheadline)
                                .foregroundStyle(.tertiary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 40)
                    }
                } else {
                    Section {
                        ForEach(filteredNotifications) { notification in
                            NotificationRow(notification: notification)
                                .onTapGesture {
                                    viewModel.markAsRead(notification)
                                }
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Notifications")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                if !viewModel.notifications.isEmpty {
                    Button("Read All") {
                        viewModel.markAllAsRead()
                    }
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(accent)
                }
            }
        }
        .toolbar(.visible, for: .navigationBar)
        .onAppear {
            viewModel.fetchNotifications(forRole: userRole, userID: userID)
        }
        .onDisappear {
            viewModel.stopNotificationsListener()
        }
    }
}

// MARK: - Notification Row

private struct NotificationRow: View {
    let notification: NotificationItem
    
    private var iconName: String {
        switch notification.type {
        case .tripRejected:         return "xmark.circle.fill"
        case .maintenanceRejected:  return "wrench.trianglebadge.exclamationmark"
        case .maintenanceCompleted: return "checkmark.seal.fill"
        case .vehicleBreakdownReport: return "exclamationmark.engine.fill"
        case .tripDelayed:          return "clock.badge.exclamationmark"
        case .inspectionDueAlert:   return "calendar.badge.exclamationmark"
        case .newTripAssigned:      return "truck.box.fill"
        case .newWorkOrderAssigned: return "wrench.and.screwdriver.fill"
        case .newInspectionAssigned: return "magnifyingglass.circle.fill"
        case .geofenceViolation:    return "exclamationmark.triangle.fill"
        case .emergency:
            return "exclamationmark.triangle.fill"
        }
    }
    
    private var iconColor: Color {
        switch notification.type {
        case .tripRejected, .maintenanceRejected, .geofenceViolation, .vehicleBreakdownReport:
            return .red
        case .maintenanceCompleted:
            return .green
        case .newTripAssigned:
            return Color(red: 0.10, green: 0.65, blue: 0.85)
        case .newWorkOrderAssigned, .newInspectionAssigned:
            return .orange
        case .tripDelayed:
            return .red
        case .inspectionDueAlert:
            return .orange
        case .emergency:
            return .red
        }
    }
    
    private var timeAgo: String {
        let interval = Date().timeIntervalSince(notification.createdAt)
        if interval < 60 { return "Just now" }
        if interval < 3600 { return "\(Int(interval / 60))m ago" }
        if interval < 86400 { return "\(Int(interval / 3600))h ago" }
        return "\(Int(interval / 86400))d ago"
    }
    
    var body: some View {
        HStack(spacing: 12) {
            // Icon
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(iconColor.opacity(0.12))
                    .frame(width: 40, height: 40)
                Image(systemName: iconName)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(iconColor)
            }
            
            // Content
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(notification.title)
                        .font(.subheadline)
                        .fontWeight(notification.isRead ? .regular : .semibold)
                        .foregroundStyle(.primary)
                    
                    Spacer()
                    
                    Text(timeAgo)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
                
                Text(notification.message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            
            // Unread indicator
            if !notification.isRead {
                Circle()
                    .fill(Color(red: 0.10, green: 0.65, blue: 0.85))
                    .frame(width: 8, height: 8)
            }
        }
        .padding(.vertical, 4)
        .opacity(notification.isRead ? 0.7 : 1.0)
    }
}

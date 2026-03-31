//
//  FleetMaintenanceView.swift
//  FMS
//
//  Fleet Manager's centralized maintenance control panel.
//  This is DIFFERENT from MaintenanceDashboardView (used by maintenance personnel).
//

import SwiftUI

struct FleetMaintenanceView: View {
    @StateObject private var maintenanceVM = MaintenanceViewModel()
    @State private var selectedStatus: String = "Pending"

    private let statusFilters = ["Pending", "In Progress", "Completed"]

    private var filteredAssignments: [MaintenanceAssignment] {
        maintenanceVM.assignments.filter { $0.status.rawValue == selectedStatus }
    }

    private var pendingCount: Int {
        maintenanceVM.assignments.filter { $0.status == MaintenanceTaskStatus.pending }.count
    }
    private var inProgressCount: Int {
        maintenanceVM.assignments.filter { $0.status == MaintenanceTaskStatus.inProgress }.count
    }
    private var completedCount: Int {
        maintenanceVM.assignments.filter { $0.status == MaintenanceTaskStatus.completed }.count
    }

    var body: some View {
        List {
            // MARK: - KPI Summary
            Section {
                HStack(spacing: 0) {
                    KPICell(count: pendingCount, label: "Pending", color: .orange)
                    Divider().frame(height: 40)
                    KPICell(count: inProgressCount, label: "In Progress", color: .blue)
                    Divider().frame(height: 40)
                    KPICell(count: completedCount, label: "Completed", color: .green)
                }
                .padding(.vertical, 4)
            }

            // MARK: - Segmented Filter
            Section {
                Picker("Status", selection: $selectedStatus) {
                    ForEach(statusFilters, id: \.self) { status in
                        Text(status).tag(status)
                    }
                }
                .pickerStyle(.segmented)
            }

            // MARK: - Maintenance List
            Section(header: Text("\(filteredAssignments.count) \(selectedStatus) Tasks")) {
                if filteredAssignments.isEmpty {
                    VStack(spacing: 14) {
                        Image(systemName: emptyStateIcon)
                            .font(.system(size: 36))
                            .foregroundStyle(AppColors.accent.opacity(0.9))
                        Text("No \(selectedStatus.lowercased()) tasks")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 40)
                } else {
                    ForEach(filteredAssignments) { assignment in
                        NavigationLink(destination: MaintenanceDetailView(assignment: assignment)) {
                            FleetMaintenanceRow(assignment: assignment)
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Maintenance")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                NavigationLink(destination: FleetCreateWorkOrderView()) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                        .foregroundStyle(AppColors.accent)
                }
            }
        }
        .toolbar(.visible, for: .navigationBar)
    }

    private var emptyStateIcon: String {
        switch selectedStatus {
        case "Pending": return "clock.badge.questionmark"
        case "In Progress": return "wrench.and.screwdriver"
        case "Completed": return "checkmark.seal"
        default: return "tray"
        }
    }
}

// MARK: - KPI Cell

private struct KPICell: View {
    let count: Int
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text("\(count)")
                .font(.title2.bold())
                .foregroundStyle(color)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Row View

private struct FleetMaintenanceRow: View {
    let assignment: MaintenanceAssignment

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Top row: Vehicle + Status
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(assignment.vehicleName.isEmpty ? assignment.vehicleID : assignment.vehicleName)
                        .font(.subheadline.weight(.semibold))
                    Text("ID: \(String(assignment.vehicleID.prefix(8)))")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }

                Spacer()

                StatusBadgeView(status: assignment.status.rawValue)
            }

            // Middle row: Personnel
            HStack(spacing: 6) {
                Image(systemName: "person.fill")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text(assignment.assignedPersonnelName.isEmpty ? "Unassigned" : assignment.assignedPersonnelName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            // Bottom row: Priority + ETA
            HStack {
                PriorityBadgeView(priority: assignment.priority.rawValue)

                Spacer()

                HStack(spacing: 4) {
                    Image(systemName: "clock")
                        .font(.caption2)
                    Text(assignment.estimatedCompletionTime)
                        .font(.caption)
                }
                .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    NavigationStack {
        FleetMaintenanceView()
    }
}

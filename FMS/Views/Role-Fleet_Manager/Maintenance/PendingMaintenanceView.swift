//
//  PendingMaintenanceView.swift
//  FMS
//
//  Shows all vehicles under maintenance with assignment details.
//  Accessible from Fleet Manager dashboard.
//

import SwiftUI

struct PendingMaintenanceView: View {
    @StateObject private var maintenanceVM = MaintenanceViewModel()
    @State private var selectedFilter: String = "All"
    
    private let accent = Color(red: 0.10, green: 0.65, blue: 0.85)
    private let filters = ["All", "Pending", "In Progress", "Completed"]
    
    private var filteredAssignments: [MaintenanceAssignment] {
        if selectedFilter == "All" {
            return maintenanceVM.assignments
        }
        return maintenanceVM.assignments.filter { $0.status.rawValue == selectedFilter }
    }
    
    var body: some View {
        List {
            // Stats Section
            Section {
                HStack(spacing: 16) {
                    MaintenanceStatView(
                        count: maintenanceVM.assignments.filter { $0.status == .pending }.count,
                        label: "Pending",
                        color: .orange
                    )
                    MaintenanceStatView(
                        count: maintenanceVM.assignments.filter { $0.status == .inProgress }.count,
                        label: "In Progress",
                        color: accent
                    )
                    MaintenanceStatView(
                        count: maintenanceVM.assignments.filter { $0.status == .completed }.count,
                        label: "Completed",
                        color: .green
                    )
                }
                .padding(.vertical, 8)
            }
            
            // Filter
            Section {
                Picker("Filter", selection: $selectedFilter) {
                    ForEach(filters, id: \.self) { Text($0).tag($0) }
                }
                .pickerStyle(SegmentedPickerStyle())
            }
            
            // Assignments List
            Section(header: Text("\(filteredAssignments.count) Assignments")) {
                if filteredAssignments.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "wrench.and.screwdriver")
                            .font(.system(size: 40))
                            .foregroundStyle(AppColors.accent)
                        Text("No \(selectedFilter.lowercased()) maintenance tasks")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 30)
                } else {
                    ForEach(filteredAssignments) { assignment in
                        NavigationLink(destination: MaintenanceDetailView(assignment: assignment)) {
                            MaintenanceAssignmentRow(assignment: assignment)
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Maintenance")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { }
    }
}

// MARK: - Stat View

private struct MaintenanceStatView: View {
    let count: Int
    let label: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 6) {
            Text("\(count)")
                .font(.title2.bold())
                .foregroundStyle(color)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(color.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: - Assignment Row

private struct MaintenanceAssignmentRow: View {
    let assignment: MaintenanceAssignment
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(assignment.vehicleName.isEmpty ? assignment.vehicleID : assignment.vehicleName)
                        .font(.subheadline.weight(.semibold))
                    Text("Assigned to: \(assignment.assignedPersonnelName.isEmpty ? "Unassigned" : assignment.assignedPersonnelName)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
                
                StatusBadgeView(status: assignment.status.rawValue)
            }
            
            HStack(spacing: 12) {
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

// MARK: - Detail View

struct MaintenanceDetailView: View {
    let assignment: MaintenanceAssignment
    
    var body: some View {
        List {
            Section("Vehicle Information") {
                HStack {
                    Text("Vehicle ID")
                    Spacer()
                    Text(assignment.vehicleID)
                        .foregroundStyle(.secondary)
                }
                HStack {
                    Text("Vehicle Name")
                    Spacer()
                    Text(assignment.vehicleName.isEmpty ? "—" : assignment.vehicleName)
                        .foregroundStyle(.secondary)
                }
            }
            
            Section("Assignment Details") {
                HStack {
                    Text("Personnel")
                    Spacer()
                    Text(assignment.assignedPersonnelName.isEmpty ? "Unassigned" : assignment.assignedPersonnelName)
                        .foregroundStyle(.secondary)
                }
                HStack {
                    Text("Priority")
                    Spacer()
                    PriorityBadgeView(priority: assignment.priority.rawValue)
                }
                HStack {
                    Text("Status")
                    Spacer()
                    StatusBadgeView(status: assignment.status.rawValue)
                }
                HStack {
                    Text("Est. Completion")
                    Spacer()
                    Text(assignment.estimatedCompletionTime)
                        .foregroundStyle(.secondary)
                }
            }
            
            Section("Timeline") {
                HStack {
                    Text("Created")
                    Spacer()
                    Text(assignment.createdAt, style: .date)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Maintenance Details")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        PendingMaintenanceView()
    }
}

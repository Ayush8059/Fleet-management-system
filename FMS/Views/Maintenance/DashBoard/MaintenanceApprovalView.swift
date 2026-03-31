//
//  MaintenanceApprovalView.swift
//  FMS
//
//  Approval flow for maintenance personnel to accept/reject assigned tasks.
//

import SwiftUI
import FirebaseAuth

struct MaintenanceApprovalView: View {
    @StateObject private var maintenanceVM = MaintenanceViewModel()
    
    private let accent = Color(red: 0.10, green: 0.65, blue: 0.85)
    
    private var currentUserID: String {
        Auth.auth().currentUser?.uid ?? ""
    }
    
    private var myAssignments: [MaintenanceAssignment] {
        maintenanceVM.assignments.filter { $0.assignedPersonnelID == currentUserID }
    }
    
    private var pendingAssignments: [MaintenanceAssignment] {
        myAssignments.filter { $0.status == MaintenanceTaskStatus.pending }
    }
    
    private var activeAssignments: [MaintenanceAssignment] {
        myAssignments.filter { $0.status == MaintenanceTaskStatus.inProgress }
    }
    
    private var completedAssignments: [MaintenanceAssignment] {
        myAssignments.filter { $0.status == MaintenanceTaskStatus.completed || $0.status == MaintenanceTaskStatus.rejected }
    }
    
    var body: some View {
        List {
            // Pending Approval Section
            if !pendingAssignments.isEmpty {
                Section(header: Label("Pending Approval", systemImage: "clock.badge.exclamationmark")) {
                    ForEach(pendingAssignments) { assignment in
                        ApprovalCard(
                            assignment: assignment,
                            onAccept: {
                                maintenanceVM.updateAssignmentStatus(
                                    assignmentID: assignment.id,
                                    newStatus: MaintenanceTaskStatus.inProgress
                                )
                            },
                            onReject: {
                                maintenanceVM.updateAssignmentStatus(
                                    assignmentID: assignment.id,
                                    newStatus: MaintenanceTaskStatus.rejected
                                )
                            }
                        )
                    }
                }
            }
            
            // Active Tasks Section
            if !activeAssignments.isEmpty {
                Section(header: Label("In Progress", systemImage: "wrench.and.screwdriver")) {
                    ForEach(activeAssignments) { assignment in
                        ActiveTaskCard(assignment: assignment) {
                            maintenanceVM.updateAssignmentStatus(
                                assignmentID: assignment.id,
                                newStatus: MaintenanceTaskStatus.completed
                            )
                        }
                    }
                }
            }
            
            // Completed / Rejected
            if !completedAssignments.isEmpty {
                Section(header: Label("History", systemImage: "clock.arrow.circlepath")) {
                    ForEach(completedAssignments) { assignment in
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(assignment.vehicleName.isEmpty ? assignment.vehicleID : assignment.vehicleName)
                                    .font(.subheadline.weight(.medium))
                                Text(assignment.createdAt, style: .date)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            StatusBadgeView(status: assignment.status.rawValue)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            
            // Empty State
            if myAssignments.isEmpty {
                Section {
                    VStack(spacing: 16) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 48))
                            .foregroundStyle(.green.opacity(0.5))
                        Text("No Assignments")
                            .font(.headline)
                            .foregroundStyle(.secondary)
                        Text("You don't have any maintenance tasks assigned.")
                            .font(.subheadline)
                            .foregroundStyle(.tertiary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 40)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("My Assignments")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Approval Card (Accept / Reject)

private struct ApprovalCard: View {
    let assignment: MaintenanceAssignment
    let onAccept: () -> Void
    let onReject: () -> Void
    
    private let accent = Color(red: 0.10, green: 0.65, blue: 0.85)
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Vehicle Info
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(assignment.vehicleName.isEmpty ? assignment.vehicleID : assignment.vehicleName)
                        .font(.subheadline.weight(.semibold))
                    Text("Est. Time: \(assignment.estimatedCompletionTime)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                PriorityBadgeView(priority: assignment.priority.rawValue)
            }
            
            // Action Buttons
            HStack(spacing: 12) {
                Button(action: onAccept) {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                        Text("Accept")
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(.green, in: RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
                
                Button(action: onReject) {
                    HStack {
                        Image(systemName: "xmark.circle.fill")
                        Text("Reject")
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(.red, in: RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 6)
    }
}

// MARK: - Active Task Card (Mark Complete)

private struct ActiveTaskCard: View {
    let assignment: MaintenanceAssignment
    let onComplete: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(assignment.vehicleName.isEmpty ? assignment.vehicleID : assignment.vehicleName)
                        .font(.subheadline.weight(.semibold))
                    Text("Est. Time: \(assignment.estimatedCompletionTime)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                StatusBadgeView(status: "In Progress")
            }
            
            Button(action: onComplete) {
                HStack {
                    Image(systemName: "checkmark.seal.fill")
                    Text("Mark Completed")
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(Color(red: 0.10, green: 0.65, blue: 0.85), in: RoundedRectangle(cornerRadius: 10))
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 6)
    }
}

#Preview {
    NavigationStack {
        MaintenanceApprovalView()
    }
}

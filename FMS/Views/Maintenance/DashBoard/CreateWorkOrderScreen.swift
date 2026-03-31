import SwiftUI
import UIKit

struct CreateWorkOrderScreen: View {
    let request: MaintenanceRequestModel
    @Environment(\.dismiss) var dismiss
    
    @StateObject private var maintenanceVM = MaintenanceViewModel()

    @State private var issueDescription: String
    @State private var selectedPriority: RequestPriority
    @State private var notes: String = ""

    init(request: MaintenanceRequestModel) {
        self.request = request
        _issueDescription = State(initialValue: request.issueDescription)
        _selectedPriority = State(initialValue: RequestPriority(rawValue: request.priority.capitalized) ?? .low)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {

                    // ── Vehicle Info Card ─────────────────────────────
                    VStack(spacing: 0) {
                        DetailRow(label: "Vehicle", value: request.vehicleID, icon: "car.fill", color: MaintenanceTheme.tealAccent)
                        Divider().padding(.leading, 48)
                        DetailRow(label: "Driver",  value: request.reportedBy, icon: "person.fill", color: MaintenanceTheme.tealAccent)
                        Divider().padding(.leading, 48)
                        DetailRow(label: "Reported", value: request.reportedAt.formatted(date: .omitted, time: .shortened), icon: "clock.fill", color: MaintenanceTheme.tealAccent)
                    }
                    .padding(8)
                    .background(MaintenanceTheme.cardBackground,
                                in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .shadow(color: .black.opacity(0.06), radius: 10, x: 0, y: 3)
                    .padding(.horizontal, 16)

                    // ── Priority Picker ───────────────────────────────
                    VStack(alignment: .leading, spacing: 12) {
                        SectionLabel(text: "Priority")

                        HStack(spacing: 12) {
                            ForEach(RequestPriority.allCases, id: \.self) { p in
                                PremiumPriorityCard(
                                    priority: p,
                                    isSelected: selectedPriority == p
                                ) { 
                                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                    selectedPriority = p 
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16)

                    // ── Issue Description ────────────────────────────
                    VStack(alignment: .leading, spacing: 8) {
                        SectionLabel(text: "Issue Description")
                        TextEditor(text: $issueDescription)
                            .frame(minHeight: 90)
                            .padding(12)
                            .background(MaintenanceTheme.cardBackground,
                                        in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
                    }
                    .padding(.horizontal, 16)

                    // ── Optional Notes ───────────────────────────────
                    VStack(alignment: .leading, spacing: 8) {
                        SectionLabel(text: "Technician Notes (optional)")
                        TextEditor(text: $notes)
                            .frame(minHeight: 100)
                            .padding(12)
                            .background(MaintenanceTheme.cardBackground,
                                        in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
                    }
                    .padding(.horizontal, 16)
                }
                .padding(.top, 20)
                .padding(.bottom, 100)
            }
            .background(MaintenanceTheme.background.ignoresSafeArea())

            // ── Floating Action Button ────────────────────────────────
            .safeAreaInset(edge: .bottom) {
                Button {
                    let autoStaff = maintenanceVM.autoAssignPersonnel()
                    let personnelID = autoStaff?.id ?? "Unassigned"
                    let personnelName = autoStaff?.name ?? "Unassigned Tech"

                    let order = WorkOrder(
                        vehicleID: request.vehicleID,
                        vehicleName: request.vehicleName,
                        issueSummary: issueDescription,
                        priority: selectedPriority,
                        status: .active,
                        assignedPersonnelID: personnelID,
                        createdAt: Date()
                    )
                    
                    FirestoreService.shared.addWorkOrder(order) { _ in }
                    
                    maintenanceVM.createAssignment(
                        vehicleID: request.vehicleID,
                        vehicleName: request.vehicleName,
                        personnelID: personnelID,
                        personnelName: personnelName,
                        priority: selectedPriority,
                        estimatedTime: "TBD",
                        issueDescription: issueDescription
                    ) { _ in }
                    
                    FirestoreService.shared.updateMaintenanceRequestStatus(requestID: request.id, newStatus: "Assigned") { _ in
                        dismiss()
                    }
                } label: {
                    Label("Create Work Order", systemImage: "plus.circle.fill")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            LinearGradient(
                                colors: [MaintenanceTheme.tealAccent, MaintenanceTheme.tealDeep],
                                startPoint: .leading,
                                endPoint: .trailing
                            ),
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                        )
                        .shadow(color: MaintenanceTheme.tealAccent.opacity(0.4), radius: 10, x: 0, y: 4)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(.ultraThinMaterial)
            }

            .navigationTitle("Create Work Order")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

// MARK: - Helpers

private struct SectionLabel: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(.secondary)
            .textCase(.uppercase)
            .tracking(0.5)
    }
}

#Preview {
    Text("Preview Disabled")
}

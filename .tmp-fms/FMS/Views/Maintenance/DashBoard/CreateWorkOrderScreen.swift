import SwiftUI

struct CreateWorkOrderScreen: View {
    let request: MockMaintenanceRequest
    @Environment(\.dismiss) var dismiss

    @State private var issueDescription: String
    @State private var selectedPriority: RequestPriority
    @State private var notes: String = ""

    init(request: MockMaintenanceRequest) {
        self.request = request
        _issueDescription = State(initialValue: request.issueDescription)
        _selectedPriority = State(initialValue: request.priority)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {

                    // ── Vehicle Info Card ─────────────────────────────
                    VStack(spacing: 0) {
                        WOInfoRow(label: "Vehicle", value: request.vehicleID, icon: "car.fill")
                        Divider().padding(.leading, 48)
                        WOInfoRow(label: "Driver",  value: request.driverName, icon: "person.fill")
                        Divider().padding(.leading, 48)
                        WOInfoRow(label: "Reported", value: request.timeReported.formatted(date: .omitted, time: .shortened), icon: "clock.fill")
                    }
                    .background(MaintenanceTheme.cardBackground,
                                in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .shadow(color: .black.opacity(0.06), radius: 10, x: 0, y: 3)
                    .padding(.horizontal, 16)

                    // ── Priority Picker ───────────────────────────────
                    VStack(alignment: .leading, spacing: 12) {
                        SectionLabel(text: "Priority")

                        HStack(spacing: 10) {
                            ForEach(RequestPriority.allCases, id: \.self) { p in
                                PriorityToggleTile(
                                    priority: p,
                                    isSelected: selectedPriority == p
                                ) { selectedPriority = p }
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
                .padding(.bottom, 100)   // room for floating button
            }
            .background(MaintenanceTheme.background.ignoresSafeArea())

            // ── Floating Action Button ────────────────────────────────
            .safeAreaInset(edge: .bottom) {
                Button {
                    dismiss()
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

private struct WOInfoRow: View {
    let label: String
    let value: String
    let icon: String

    var body: some View {
        HStack(spacing: 12) {
            IconBadge(systemName: icon, color: MaintenanceTheme.tealAccent, size: 30)
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.semibold))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }
}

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

private struct PriorityToggleTile: View {
    let priority: RequestPriority
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: priority.icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(isSelected ? .white : priority.color)
                Text(priority.rawValue)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(isSelected ? .white : .primary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                isSelected
                    ? priority.color
                    : priority.color.opacity(0.1),
                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    CreateWorkOrderScreen(request: mockRequests[0])
}
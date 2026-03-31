import SwiftUI

struct ScheduledMaintenanceDetail: View {
    let service: MockScheduledService
    @Environment(\.dismiss) var dismiss

    @State private var check1 = false
    @State private var check2 = false
    @State private var check3 = false
    @State private var technicianNotes: String = ""

    private var completedChecks: Int { [check1, check2, check3].filter { $0 }.count }
    private var canComplete: Bool    { completedChecks == 3 }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {

                    // ── Service Summary Card ──────────────────────────
                    MaintenanceGlassCard {
                        VStack(spacing: 0) {
                            DetailRow(label: "Vehicle ID",    value: service.vehicleID,
                                      icon: "car.fill",       color: MaintenanceTheme.tealAccent)
                            Divider().padding(.leading, 44)
                            DetailRow(label: "Service Type",  value: service.serviceType,
                                      icon: "wrench.and.screwdriver.fill", color: MaintenanceTheme.tealAccent)
                            Divider().padding(.leading, 44)
                            DetailRow(
                                label: "Scheduled For",
                                value: service.scheduledDate.formatted(date: .abbreviated, time: .omitted),
                                icon: "calendar",
                                color: service.status.color
                            )
                        }
                    }
                    .padding(.horizontal, 16)

                    // ── Checklist Progress ────────────────────────────
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            MaintenanceSectionHeader(title: "Maintenance Checklist")
                            Spacer()
                            Text("\(completedChecks)/3")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(canComplete ? MaintenanceTheme.priorityLow : .secondary)
                        }
                        .padding(.horizontal, 16)

                        // Mini progress bar
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color(.systemGray5))
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [MaintenanceTheme.tealAccent, MaintenanceTheme.priorityLow],
                                            startPoint: .leading, endPoint: .trailing
                                        )
                                    )
                                    .frame(width: geo.size.width * CGFloat(completedChecks) / 3)
                                    .animation(.spring(response: 0.4), value: completedChecks)
                            }
                            .frame(height: 6)
                        }
                        .frame(height: 6)
                        .padding(.horizontal, 16)

                        MaintenanceGlassCard {
                            VStack(spacing: 0) {
                                ChecklistRow(label: "Fluid Levels Checked",
                                             icon: "drop.fill", isOn: $check1)
                                Divider()
                                ChecklistRow(label: "Filters Replaced",
                                             icon: "arrow.triangle.2.circlepath", isOn: $check2)
                                Divider()
                                ChecklistRow(label: "System Diagnostics Passed",
                                             icon: "stethoscope", isOn: $check3)
                            }
                        }
                        .padding(.horizontal, 16)
                    }

                    // ── Technician Notes ─────────────────────────────
                    VStack(alignment: .leading, spacing: 8) {
                        MaintenanceSectionHeader(title: "Technician Notes")
                            .padding(.horizontal, 16)

                        ZStack(alignment: .topLeading) {
                            TextEditor(text: $technicianNotes)
                                .frame(minHeight: 120)
                                .padding(12)
                                .background(MaintenanceTheme.cardBackground,
                                            in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)

                            if technicianNotes.isEmpty {
                                Text("Add notes about parts used, observations, etc.")
                                    .font(.subheadline)
                                    .foregroundStyle(.tertiary)
                                    .padding(18)
                                    .allowsHitTesting(false)
                            }
                        }
                        .padding(.horizontal, 16)
                    }

                    // ── Complete Button ──────────────────────────────
                    Button {
                        dismiss()
                    } label: {
                        HStack {
                            Image(systemName: canComplete ? "checkmark.seal.fill" : "lock.fill")
                            Text(canComplete ? "Complete Maintenance" : "Complete All Checks First")
                        }
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            canComplete
                                ? LinearGradient(
                                    colors: [MaintenanceTheme.priorityLow, MaintenanceTheme.tealAccent],
                                    startPoint: .leading, endPoint: .trailing
                                  )
                                : LinearGradient(
                                    colors: [Color(.systemGray3), Color(.systemGray3)],
                                    startPoint: .leading, endPoint: .trailing
                                  ),
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                        )
                        .shadow(color: canComplete ? MaintenanceTheme.priorityLow.opacity(0.35) : .clear,
                                radius: 8, x: 0, y: 4)
                    }
                    .disabled(!canComplete)
                    .padding(.horizontal, 16)
                    .animation(.easeInOut(duration: 0.2), value: canComplete)
                }
                .padding(.top, 20)
                .padding(.bottom, 40)
            }
            .background(MaintenanceTheme.background.ignoresSafeArea())
            .navigationTitle("Service Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

// MARK: - Helpers

private struct DetailRow: View {
    let label: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        HStack(spacing: 10) {
            IconBadge(systemName: icon, color: color, size: 30)
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, 12)
    }
}

private struct ChecklistRow: View {
    let label: String
    let icon: String
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.subheadline)
                    .foregroundStyle(isOn ? MaintenanceTheme.priorityLow : .secondary)
                    .frame(width: 20)
                Text(label)
                    .font(.subheadline)
            }
        }
        .tint(MaintenanceTheme.priorityLow)
        .padding(.vertical, 4)
    }
}

#Preview {
    ScheduledMaintenanceDetail(service: mockServices[0])
}
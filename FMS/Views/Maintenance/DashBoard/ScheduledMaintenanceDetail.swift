import SwiftUI

struct ScheduledMaintenanceDetail: View {
    let service: MaintenanceAssignment
    @Environment(\.dismiss) var dismiss
    
    // Checklist State
    @State private var checklist = [
        MaintenanceChecklistItem(label: "Fluid Levels Checked", icon: "drop.fill", isDone: true),
        MaintenanceChecklistItem(label: "Filters Replaced", icon: "arrow.triangle.2.circlepath", isDone: true),
        MaintenanceChecklistItem(label: "System Diagnostics Passed", icon: "stethoscope", isDone: true)
    ]

    private var completedCount: Int { checklist.filter { $0.isDone }.count }
    private var progress: Double { Double(completedCount) / Double(checklist.count) }

    private var statusColor: Color {
        switch service.status {
        case .pending:   return MaintenanceTheme.statusInspection
        case .inProgress: return MaintenanceTheme.statusInProgress
        case .completed: return MaintenanceTheme.statusCompleted
        case .rejected:  return MaintenanceTheme.priorityHigh
        }
    }

    private var mutedText: Color { MaintenanceTheme.textSecondary }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {

                    // ── Service Summary Card ──────────────────────────
                    MaintenanceGlassCard {
                        VStack(spacing: 0) {
                            DetailRow(label: "Vehicle",       value: service.vehicleName.isEmpty ? service.vehicleID : service.vehicleName,
                                      icon: "car.fill",       color: MaintenanceTheme.tealAccent)
                            Divider().padding(.leading, 44)
                            
                            if let driver = service.driverName, !driver.isEmpty {
                                DetailRow(label: "Driver Assigned", value: driver,
                                          icon: "person.fill",    color: MaintenanceTheme.tealAccent)
                                Divider().padding(.leading, 44)
                            }
                            
                            DetailRow(label: "Service Type",  value: service.issueDescription ?? "\(service.priority.rawValue) Priority",
                                      icon: "wrench.and.screwdriver.fill", color: MaintenanceTheme.tealAccent)
                            Divider().padding(.leading, 44)
                            DetailRow(
                                label: "Scheduled For",
                                value: service.createdAt.formatted(date: .abbreviated, time: .omitted),
                                icon: "calendar",
                                color: statusColor
                            )
                        }
                    }
                    .padding(.horizontal, 16)

                    // ── Checklist Progress ────────────────────────────
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            MaintenanceSectionHeader(title: "Maintenance Checklist")
                            Spacer()
                            Text("\(completedCount)/\(checklist.count)")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundStyle(MaintenanceTheme.tealAccent)
                        }
                        .padding(.horizontal, 16)

                        // Dynamic progress bar
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(MaintenanceTheme.secondaryCard)
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [MaintenanceTheme.tealAccent.opacity(0.8), MaintenanceTheme.tealAccent],
                                            startPoint: .leading, endPoint: .trailing
                                        )
                                    )
                                    .frame(width: geo.size.width * CGFloat(progress))
                            }
                        }
                        .frame(height: 8)
                        .padding(.horizontal, 16)

                        MaintenanceGlassCard {
                            VStack(spacing: 0) {
                                ForEach(0..<checklist.count, id: \.self) { index in
                                    ChecklistToggleRow(item: $checklist[index])
                                    if index < checklist.count - 1 {
                                        Divider()
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                    }

                    // ── Technician Notes ─────────────────────────────
                    VStack(alignment: .leading, spacing: 12) {
                        MaintenanceSectionHeader(title: "Technician Notes")
                            .padding(.horizontal, 16)

                        VStack(alignment: .leading, spacing: 12) {
                            Text("Service log items are now editable. Please confirm all tasks are completed before finalizing.")
                                .font(.system(size: 14))
                                .foregroundStyle(MaintenanceTheme.textSecondary)
                                .lineSpacing(4)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(MaintenanceTheme.cardBackground,
                                    in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(MaintenanceTheme.border, lineWidth: 1)
                        )
                        .padding(.horizontal, 16)
                    }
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
                        .foregroundStyle(mutedText)
                }
            }
        }
    }
}

// MARK: - Models & Helpers

struct MaintenanceChecklistItem: Identifiable {
    let id = UUID()
    let label: String
    let icon: String
    var isDone: Bool
}

private struct ChecklistToggleRow: View {
    @Binding var item: MaintenanceChecklistItem

    var body: some View {
        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                item.isDone.toggle()
            }
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(item.isDone ? MaintenanceTheme.tealAccent.opacity(0.15) : MaintenanceTheme.secondaryCard)
                        .frame(width: 36, height: 36)
                    Image(systemName: item.icon)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(item.isDone ? MaintenanceTheme.tealAccent : MaintenanceTheme.textSecondary)
                }
                
                Text(item.label)
                    .font(.system(size: 15, weight: item.isDone ? .medium : .regular))
                    .foregroundStyle(item.isDone ? MaintenanceTheme.textPrimary : MaintenanceTheme.textSecondary)
                
                Spacer()
                
                ZStack {
                    if item.isDone {
                        Circle()
                            .fill(MaintenanceTheme.tealAccent)
                            .frame(width: 24, height: 24)
                            .transition(.scale.combined(with: .opacity))
                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.white)
                    } else {
                        Circle()
                            .stroke(MaintenanceTheme.border, lineWidth: 2)
                            .frame(width: 24, height: 24)
                    }
                }
            }
            .padding(.vertical, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    Text("Preview Disabled")
}

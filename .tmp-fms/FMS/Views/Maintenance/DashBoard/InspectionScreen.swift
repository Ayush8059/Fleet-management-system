import SwiftUI

struct InspectionScreen: View {
    let order: MockWorkOrder
    @Environment(\.dismiss) var dismiss

    @State private var repairNotes: String = ""
    @State private var beforePhotoDone  = false
    @State private var causeIdentified  = false
    @State private var partsChecked     = false
    @State private var repairStarted    = false
    @State private var afterPhotoDone   = false

    private var readyToStart: Bool { beforePhotoDone && causeIdentified && partsChecked }
    private var readyToComplete: Bool { readyToStart && repairStarted && afterPhotoDone }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {

                    // ── Vehicle Header Card ───────────────────────────
                    MaintenanceGlassCard {
                        HStack(spacing: 14) {
                            IconBadge(systemName: "car.fill",
                                      color: MaintenanceTheme.tealAccent, size: 46)

                            VStack(alignment: .leading, spacing: 4) {
                                Text(order.vehicleID)
                                    .font(.title2.weight(.bold))
                                Text(order.issueSummary)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }

                            Spacer()

                            MaintenanceStatusBadge(
                                status: order.priority.rawValue,
                                color: order.priority.color
                            )
                        }
                    }
                    .padding(.horizontal, 16)

                    // ── Progress Tracker ────────────────────────────
                    WorkflowProgressBar(
                        repairStarted: repairStarted,
                        readyToComplete: readyToComplete
                    )
                    .padding(.horizontal, 16)

                    // ── Step 1: Before Photo ─────────────────────────
                    WorkflowStepCard(
                        stepNumber: "1",
                        title: "Upload Before Photo",
                        subtitle: "Capture current state of the issue",
                        icon: "camera.fill",
                        isCompleted: $beforePhotoDone,
                        actionText: beforePhotoDone ? "Photo Captured ✓" : "Take Photo"
                    )
                    .padding(.horizontal, 16)

                    // ── Step 2: Diagnostics ──────────────────────────
                    MaintenanceGlassCard {
                        VStack(alignment: .leading, spacing: 14) {
                            HStack(spacing: 10) {
                                StepCircle(number: "2", isCompleted: causeIdentified && partsChecked)
                                Text("Diagnostics")
                                    .font(.headline)
                                Spacer()
                                if causeIdentified && partsChecked {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(MaintenanceTheme.priorityLow)
                                }
                            }

                            ToggleRow(label: "Cause Identified", icon: "magnifyingglass",
                                      isOn: $causeIdentified)
                            Divider()
                            ToggleRow(label: "Parts Availability Confirmed", icon: "shippingbox.fill",
                                      isOn: $partsChecked)
                        }
                    }
                    .padding(.horizontal, 16)

                    // ── Step 3: Repair Notes ─────────────────────────
                    MaintenanceGlassCard {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 10) {
                                StepCircle(number: "3", isCompleted: !repairNotes.isEmpty)
                                Text("Repair Notes")
                                    .font(.headline)
                                Spacer()
                            }

                            TextEditor(text: $repairNotes)
                                .frame(minHeight: 80)
                                .padding(10)
                                .background(MaintenanceTheme.background,
                                            in: RoundedRectangle(cornerRadius: 10))
                                .overlay(
                                    Group {
                                        if repairNotes.isEmpty {
                                            Text("Describe the repair plan, parts needed, etc.")
                                                .font(.subheadline)
                                                .foregroundStyle(.tertiary)
                                                .padding(14)
                                                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                                                .allowsHitTesting(false)
                                        }
                                    }
                                )
                        }
                    }
                    .padding(.horizontal, 16)

                    // ── Start Repair Button ──────────────────────────
                    if !repairStarted {
                        ActionButton(
                            title: "Start Repair",
                            icon: "wrench.fill",
                            color: MaintenanceTheme.tealAccent,
                            isEnabled: readyToStart
                        ) {
                            withAnimation(.spring(response: 0.4)) { repairStarted = true }
                        }
                        .padding(.horizontal, 16)
                    }

                    // ── Post-repair steps (animated in) ─────────────
                    if repairStarted {

                        WorkflowStepCard(
                            stepNumber: "4",
                            title: "Upload After Photo",
                            subtitle: "Confirm the repair is complete",
                            icon: "camera.fill",
                            isCompleted: $afterPhotoDone,
                            actionText: afterPhotoDone ? "Photo Captured ✓" : "Take Photo"
                        )
                        .padding(.horizontal, 16)
                        .transition(.move(edge: .bottom).combined(with: .opacity))

                        ActionButton(
                            title: "Mark Complete",
                            icon: "checkmark.seal.fill",
                            color: MaintenanceTheme.priorityLow,
                            isEnabled: readyToComplete
                        ) {
                            dismiss()
                        }
                        .padding(.horizontal, 16)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .padding(.top, 16)
                .padding(.bottom, 40)
            }
            .background(MaintenanceTheme.background.ignoresSafeArea())
            .navigationTitle("Inspection")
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

// MARK: - Workflow Progress Bar

private struct WorkflowProgressBar: View {
    let repairStarted: Bool
    let readyToComplete: Bool

    private var step: Int {
        if readyToComplete { return 3 }
        if repairStarted   { return 2 }
        return 1
    }

    private let labels = ["Diagnose", "Repair", "Complete"]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<labels.count, id: \.self) { i in
                HStack(spacing: 0) {
                    // Circle
                    ZStack {
                        Circle()
                            .fill(i < step
                                  ? MaintenanceTheme.tealAccent
                                  : Color(.systemGray4))
                            .frame(width: 26, height: 26)
                        if i < step {
                            Image(systemName: "checkmark")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.white)
                        } else {
                            Text("\(i + 1)")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(i == step ? .white : .secondary)
                        }
                    }

                    if i < labels.count - 1 {
                        Rectangle()
                            .fill(i < step - 1
                                  ? MaintenanceTheme.tealAccent
                                  : Color(.systemGray4))
                            .frame(height: 2)
                    }
                }
                .frame(maxWidth: i < labels.count - 1 ? .infinity : nil)
            }
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 10)
        .background(MaintenanceTheme.cardBackground,
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .shadow(color: .black.opacity(0.05), radius: 6, x: 0, y: 2)
    }
}

// MARK: - Workflow Step Card

struct WorkflowStepCard: View {
    let stepNumber: String
    let title: String
    var subtitle: String = ""
    let icon: String
    @Binding var isCompleted: Bool
    let actionText: String

    var body: some View {
        MaintenanceGlassCard {
            VStack(spacing: 14) {
                HStack(spacing: 10) {
                    StepCircle(number: stepNumber, isCompleted: isCompleted)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).font(.headline)
                        if !subtitle.isEmpty {
                            Text(subtitle)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    if isCompleted {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(MaintenanceTheme.priorityLow)
                            .font(.title2)
                    }
                }

                Button {
                    withAnimation(.spring(response: 0.3)) { isCompleted.toggle() }
                } label: {
                    Label(actionText, systemImage: isCompleted ? "checkmark" : icon)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(isCompleted ? MaintenanceTheme.priorityLow : MaintenanceTheme.tealAccent)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            (isCompleted ? MaintenanceTheme.priorityLow : MaintenanceTheme.tealAccent).opacity(0.1),
                            in: RoundedRectangle(cornerRadius: 10)
                        )
                }
                .buttonStyle(.plain)
            }
        }
    }
}

// MARK: - Toggle Row

private struct ToggleRow: View {
    let label: String
    let icon: String
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            Label(label, systemImage: icon)
                .font(.subheadline)
        }
        .tint(MaintenanceTheme.tealAccent)
    }
}

// MARK: - Action Button

private struct ActionButton: View {
    let title: String
    let icon: String
    let color: Color
    let isEnabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    isEnabled
                        ? LinearGradient(colors: [color, color.opacity(0.75)],
                                         startPoint: .leading, endPoint: .trailing)
                        : LinearGradient(colors: [Color(.systemGray3), Color(.systemGray3)],
                                         startPoint: .leading, endPoint: .trailing),
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                )
                .shadow(color: isEnabled ? color.opacity(0.35) : .clear, radius: 8, x: 0, y: 4)
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
    }
}

#Preview {
    InspectionScreen(order: mockWorkOrders[0])
}
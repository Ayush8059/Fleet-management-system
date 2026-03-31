import SwiftUI
import FirebaseAuth

// MARK: - Models

extension WorkOrderStatus {

    var color: Color {
        switch self {
        case .active:      return MaintenanceTheme.statusActive
        case .inProgress:  return MaintenanceTheme.statusInProgress
        case .inspection:  return MaintenanceTheme.statusInspection
        case .completed:   return MaintenanceTheme.statusCompleted
        }
    }

    var icon: String {
        switch self {
        case .active:      return "bolt.fill"
        case .inProgress:  return "wrench.fill"
        case .inspection:  return "magnifyingglass"
        case .completed:   return "checkmark.seal.fill"
        }
    }
}

// MARK: - Design Tokens (mirrors Dashboard DT)

private enum DT {
    static let bg          = MaintenanceTheme.background
    static let surface     = MaintenanceTheme.cardBackground
    static let border      = MaintenanceTheme.border
    static let textPrimary = MaintenanceTheme.textPrimary
    static let textSec     = MaintenanceTheme.textSecondary
    static let textTert    = MaintenanceTheme.textSecondary.opacity(0.75)
    static let teal        = MaintenanceTheme.tealAccent
    static let red         = MaintenanceTheme.priorityHigh
    static let amber       = MaintenanceTheme.priorityMedium
    static let green       = MaintenanceTheme.priorityLow
}

struct MyWorkOrdersView: View {
    @EnvironmentObject var authVM: AuthViewModel
    
    @State private var selectedFilter: String = "All"
    @State private var selectedWorkOrder: WorkOrder? = nil
    @State private var orders: [WorkOrder] = []

    let filters = ["All", "Active", "In Progress", "Inspection", "Completed"]

    var filtered: [WorkOrder] {
        let currentUID = Auth.auth().currentUser?.uid ?? ""
        let isMaintenance = authVM.userRole == "maintenance"
        
        let personalOrders = orders.filter { 
            !isMaintenance || $0.assignedPersonnelID == currentUID 
        }
        
        return selectedFilter == "All"
            ? personalOrders
            : personalOrders.filter { $0.status.rawValue == selectedFilter }
    }

    var body: some View {
        ZStack {
            DT.bg.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {

                    // ── Page Header ───────────────────────────────────
                    VStack(alignment: .leading, spacing: 4) {
                        Text("MAINTENANCE")
                            .font(.system(size: 11, weight: .semibold))
                            .tracking(3)
                            .foregroundStyle(DT.teal)

                        Text("My Work Orders")
                            .font(.system(size: 34, weight: .bold))
                            .foregroundStyle(DT.textPrimary)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 24)

                    // ── Filter Row ────────────────────────────────────
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(filters, id: \.self) { f in
                                WOFilterChip(
                                    label: f,
                                    selected: selectedFilter == f,
                                    color: chipColor(f)
                                ) {
                                    withAnimation(.spring(response: 0.28, dampingFraction: 0.72)) {
                                        selectedFilter = f
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                    .padding(.bottom, 16)

                    // ── Cards ─────────────────────────────────────────
                    LazyVStack(spacing: 12) {
                        ForEach(filtered) { order in
                            WorkOrderCard(order: order)
                                .onTapGesture { selectedWorkOrder = order }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 48)
                }
            }
        }
        .onAppear {
            FirestoreService.shared.fetchWorkOrders { fetched in
                self.orders = fetched
            }
        }
        .sheet(item: $selectedWorkOrder) { order in
            if order.status == .completed {
                MaintenanceReportView(order: order)
            } else {
                InspectionScreen(order: order)
            }
        }
    }

    func chipColor(_ f: String) -> Color {
        switch f {
        case "Active":      return MaintenanceTheme.statusActive
        case "In Progress": return MaintenanceTheme.statusInProgress
        case "Inspection":  return MaintenanceTheme.statusInspection
        case "Completed":   return MaintenanceTheme.statusCompleted
        default:            return DT.teal
        }
    }
}

// MARK: - Work Order Card (mirrors Dashboard card layout)

struct WorkOrderCard: View {
    let order: WorkOrder

    private var pc: Color {
        switch order.priority {
        case .high:   return DT.red
        case .medium: return DT.amber
        case .low:    return DT.green
        }
    }

    private var surfaceTint: Color {
        order.status.color.opacity(0.12)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {

            // Row 1: Icon + Vehicle ID + Priority
            HStack(alignment: .center, spacing: 6) {
                Image(systemName: "car.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(DT.teal)

                Text(order.vehicleName)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(DT.textPrimary)

                Spacer()

                HStack(spacing: 6) {
                    Circle().fill(pc).frame(width: 8, height: 8)
                    Text(order.priority.rawValue.uppercased())
                        .font(.system(size: 11, weight: .bold))
                        .tracking(0.5)
                        .foregroundStyle(DT.textPrimary)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(DT.textSec)
                        .padding(.leading, 2)
                }
            }

            // Row 2: Issue
            Text(order.issueSummary)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(DT.textSec)
                .lineLimit(2)

            // Row 3: Status strip
            HStack(spacing: 8) {
                Image(systemName: order.status.icon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(order.status.color)

                Text(order.status.rawValue)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(order.status.color)

                Spacer()

                // Mini progress pill
                StatusProgressPill(status: order.status)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(surfaceTint, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(DT.surface)
        )
        .shadow(color: Color.black.opacity(0.03), radius: 8, x: 0, y: 2)
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(DT.border.opacity(0.6), lineWidth: 1)
        )
        .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

// MARK: - Status Progress Pill

private struct StatusProgressPill: View {
    let status: WorkOrderStatus

    private var steps: [WorkOrderStatus] { [.active, .inProgress, .inspection, .completed] }

    private var progress: Int {
        steps.firstIndex(of: status) ?? 0
    }

    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<steps.count, id: \.self) { i in
                Capsule()
                    .fill(i <= progress ? status.color : DT.border.opacity(0.8))
                    .frame(width: i == progress ? 16 : 6, height: 6)
                    .animation(.spring(response: 0.3), value: progress)
            }
        }
    }
}

// MARK: - Filter Chip (matching Dashboard)

private struct WOFilterChip: View {
    let label: String
    let selected: Bool
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                if selected {
                    Circle()
                        .fill(color)
                        .frame(width: 5, height: 5)
                }
                Text(label)
                    .font(.system(size: 13, weight: selected ? .semibold : .regular))
                    .foregroundStyle(selected ? color : DT.textSec)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(selected ? color.opacity(0.12) : DT.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .strokeBorder(
                                selected ? color.opacity(0.35) : DT.border,
                                lineWidth: 1
                            )
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    Text("Preview Disabled")
}

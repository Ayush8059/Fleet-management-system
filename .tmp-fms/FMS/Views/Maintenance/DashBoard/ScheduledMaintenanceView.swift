import SwiftUI

// MARK: - Models

enum ScheduledStatus: String, CaseIterable {
    case upcoming  = "Upcoming"
    case pending   = "Pending"
    case completed = "Completed"

    var color: Color {
        switch self {
        case .upcoming:  return MaintenanceTheme.statusInspection
        case .pending:   return MaintenanceTheme.statusInProgress
        case .completed: return MaintenanceTheme.statusCompleted
        }
    }

    var icon: String {
        switch self {
        case .upcoming:  return "calendar.badge.plus"
        case .pending:   return "hourglass.tophalf.fill"
        case .completed: return "checkmark.seal.fill"
        }
    }
}

struct MockScheduledService: Identifiable {
    let id = UUID()
    let vehicleID: String
    let serviceType: String
    let scheduledDate: Date
    let status: ScheduledStatus
}

let mockServices: [MockScheduledService] = [
    MockScheduledService(vehicleID: "V-1042", serviceType: "Oil & Filter Change",   scheduledDate: Date().addingTimeInterval(86400),  status: .upcoming),
    MockScheduledService(vehicleID: "V-2091", serviceType: "Tire Rotation",          scheduledDate: Date(),                             status: .pending),
    MockScheduledService(vehicleID: "V-3055", serviceType: "Full Brake Inspection",  scheduledDate: Date().addingTimeInterval(-86400),  status: .completed),
    MockScheduledService(vehicleID: "V-4010", serviceType: "Transmission Fluid Flush", scheduledDate: Date().addingTimeInterval(172800), status: .upcoming),
    MockScheduledService(vehicleID: "V-5088", serviceType: "Battery Replacement",    scheduledDate: Date().addingTimeInterval(-172800), status: .completed)
]

// MARK: - Design Tokens (mirrors Dashboard DT)

private enum DT {
    static let bg          = Color(.systemGroupedBackground)
    static let surface     = Color(.secondarySystemGroupedBackground)
    static let border      = Color(.separator)
    static let textPrimary = Color(.label)
    static let textSec     = Color(.secondaryLabel)
    static let textTert    = Color(.tertiaryLabel)
    static let teal        = MaintenanceTheme.tealAccent
}

// MARK: - View

struct ScheduledMaintenanceView: View {
    @State private var selectedDate: Date = Date()
    @State private var selectedFilter: String = "All"
    @State private var selectedService: MockScheduledService? = nil

    let filters = ["All", "Upcoming", "Pending", "Completed"]

    var filtered: [MockScheduledService] {
        let cal = Calendar.current
        let dateFiltered = mockServices.filter {
            cal.isDate($0.scheduledDate, inSameDayAs: selectedDate)
        }
        if selectedFilter == "All" {
            return dateFiltered
        }
        return dateFiltered.filter { $0.status.rawValue == selectedFilter }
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

                        Text("Scheduled")
                            .font(.system(size: 34, weight: .bold))
                            .foregroundStyle(DT.textPrimary)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 20)

                    // ── Calendar ──────────────────────────────────────
                    DatePicker(
                        "Select Date",
                        selection: $selectedDate,
                        displayedComponents: [.date]
                    )
                    .datePickerStyle(.graphical)
                    .tint(DT.teal)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(DT.surface)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(DT.border.opacity(0.6), lineWidth: 1)
                    )
                    .padding(.horizontal, 20)
                    .padding(.bottom, 20)

                    // ── Filter Row ────────────────────────────────────
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(filters, id: \.self) { f in
                                ScheduleFilterChip(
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
                    if filtered.isEmpty {
                        // Empty state
                        VStack(spacing: 8) {
                            Image(systemName: "calendar.badge.exclamationmark")
                                .font(.system(size: 36))
                                .foregroundStyle(DT.textTert)
                            Text("No tasks scheduled")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(DT.textSec)
                            Text("Select a different date or filter")
                                .font(.system(size: 13))
                                .foregroundStyle(DT.textTert)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 40)
                    } else {
                        LazyVStack(spacing: 12) {
                            ForEach(filtered) { service in
                                ScheduledServiceCard(service: service)
                                    .onTapGesture { selectedService = service }
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 48)
                    }
                }
            }
        }
        .sheet(item: $selectedService) { service in
            ScheduledMaintenanceDetail(service: service)
        }
    }

    func chipColor(_ f: String) -> Color {
        switch f {
        case "Upcoming":  return MaintenanceTheme.statusInspection
        case "Pending":   return MaintenanceTheme.statusInProgress
        case "Completed": return MaintenanceTheme.statusCompleted
        default:          return DT.teal
        }
    }
}

// MARK: - Scheduled Service Card (mirrors Dashboard card layout)

struct ScheduledServiceCard: View {
    let service: MockScheduledService

    private var daysText: String {
        let days = Calendar.current.dateComponents([.day], from: Date(), to: service.scheduledDate).day ?? 0
        if days == 0  { return "Today" }
        if days > 0   { return "In \(days)d" }
        return "\(abs(days))d ago"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {

            // Row 1: Icon + Vehicle ID + Status
            HStack(alignment: .center, spacing: 6) {
                Image(systemName: service.status.icon)
                    .font(.system(size: 14))
                    .foregroundStyle(service.status.color)

                Text(service.vehicleID)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(DT.textPrimary)

                Spacer()

                HStack(spacing: 4) {
                    Circle().fill(service.status.color).frame(width: 6, height: 6)
                    Text(service.status.rawValue.uppercased())
                        .font(.system(size: 11, weight: .bold))
                        .tracking(0.5)
                        .foregroundStyle(DT.textPrimary)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(DT.textSec)
                        .padding(.leading, 2)
                }
            }
            .padding(.bottom, 6)

            // Row 2: Service Type
            Text(service.serviceType)
                .font(.system(size: 15, weight: .regular))
                .foregroundStyle(DT.textSec)
                .lineLimit(2)
                .padding(.bottom, 10)

            // Row 3: Meta (date + countdown)
            HStack(alignment: .center, spacing: 0) {
                Text(service.scheduledDate, style: .date)
                Text("  •  ")
                Text(daysText)
                    .foregroundStyle(service.status.color)
            }
            .font(.system(size: 13, weight: .light))
            .foregroundStyle(DT.textTert)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(DT.surface)
        )
        .shadow(color: Color.black.opacity(0.03), radius: 8, x: 0, y: 2)
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(DT.border.opacity(0.6), lineWidth: 1)
        )
        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

// MARK: - Filter Chip (local copy matching Dashboard)

private struct ScheduleFilterChip: View {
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
    ScheduledMaintenanceView()
}
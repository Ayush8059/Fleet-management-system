import SwiftUI
import FirebaseAuth

// MARK: - Models

extension ScheduledStatus {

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

// MARK: - Design Tokens (mirrors Dashboard DT)

private enum DT {
    static let bg          = MaintenanceTheme.background
    static let surface     = MaintenanceTheme.cardBackground
    static let border      = MaintenanceTheme.border
    static let textPrimary = MaintenanceTheme.textPrimary
    static let textSec     = MaintenanceTheme.textSecondary
    static let textTert    = MaintenanceTheme.textSecondary.opacity(0.75)
    static let teal        = MaintenanceTheme.tealAccent
    static let amber       = MaintenanceTheme.priorityMedium
    static let green       = MaintenanceTheme.priorityLow
    static let red         = MaintenanceTheme.priorityHigh
}

struct ScheduledMaintenanceView: View {
    @EnvironmentObject var authVM: AuthViewModel
    
    @State private var selectedDate: Date = Date()
    @State private var selectedFilter: String = "Pending"
    @State private var selectedService: MaintenanceAssignment? = nil
    @State private var selectedInspection: Inspection? = nil
    
    @StateObject private var viewModel = MaintenanceViewModel()

    enum ScheduledTask: Identifiable {
        case assignment(MaintenanceAssignment)
        case inspection(Inspection)
        
        var id: String {
            switch self {
            case .assignment(let a): return a.id
            case .inspection(let i): return i.id
            }
        }
        
        var createdAt: Date {
            switch self {
            case .assignment(let a): return a.createdAt
            case .inspection(let i): return i.createdAt
            }
        }
        
        var status: String {
            switch self {
            case .assignment(let a): return a.status.rawValue
            case .inspection(let i): return i.status
            }
        }
        
        var assignedTo: String {
            switch self {
            case .assignment(let a): return a.assignedPersonnelID
            case .inspection(let i): return i.assignedTo
            }
        }
    }

    let filters = ["All", "Pending", "In Progress", "Completed", "Rejected"]

    var filtered: [ScheduledTask] {
        let currentUID = Auth.auth().currentUser?.uid ?? ""
        let cal = Calendar.current
        let isMaintenance = authVM.userRole == "maintenance"
        
        // Combine all
        let all: [ScheduledTask] = viewModel.assignments.map { .assignment($0) } + 
                                  viewModel.inspections.map { .inspection($0) }
        
        let personal = all.filter { task in
            !isMaintenance || task.assignedTo == currentUID
        }
        
        let dateFiltered = personal.filter {
            cal.isDate($0.createdAt, inSameDayAs: selectedDate)
        }
        
        if selectedFilter == "All" {
            return dateFiltered.sorted { $0.createdAt > $1.createdAt }
        }
        
        return dateFiltered.filter { 
            $0.status.lowercased() == selectedFilter.lowercased() 
        }.sorted { $0.createdAt > $1.createdAt }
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
                            ForEach(filtered) { task in
                                switch task {
                                case .assignment(let service):
                                    ScheduledServiceCard(service: service)
                                        .onTapGesture { selectedService = service }
                                case .inspection(let inspection):
                                    InspectionCard(inspection: inspection)
                                        .onTapGesture { selectedInspection = inspection }
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 48)
                    }
                }
            }
        }
        .onAppear {
            viewModel.fetchAssignments()
            viewModel.fetchInspections()
        }
        .sheet(item: $selectedService) { service in
            ScheduledMaintenanceDetail(service: service)
        }
        .sheet(item: $selectedInspection) { inspection in
            InspectionDetailView(inspection: inspection)
                .environmentObject(viewModel)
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

// MARK: - Scheduled Service Card
struct ScheduledServiceCard: View {
    let service: MaintenanceAssignment

    private var daysText: String {
        let days = Calendar.current.dateComponents([.day], from: Date(), to: service.createdAt).day ?? 0
        if days == 0  { return "Today" }
        if days > 0   { return "In \(days)d" }
        return "\(abs(days))d ago"
    }

    private var statusIcon: String {
        switch service.status {
        case .pending: return "clock.fill"
        case .inProgress: return "wrench.fill"
        case .completed: return "checkmark.circle.fill"
        case .rejected: return "xmark.circle.fill"
        }
    }
    
    private var statusColor: Color {
        switch service.status {
        case .pending: return DT.amber
        case .inProgress: return DT.teal
        case .completed: return DT.green
        case .rejected: return DT.red
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: 6) {
                Image(systemName: statusIcon)
                    .font(.system(size: 14))
                    .foregroundStyle(statusColor)

                Text(service.vehicleName.isEmpty ? service.vehicleID : service.vehicleName)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(DT.textPrimary)

                Spacer()

                HStack(spacing: 4) {
                    Circle().fill(statusColor).frame(width: 6, height: 6)
                    Text(service.status.rawValue.uppercased())
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(DT.textPrimary)
                }
            }
            .padding(.bottom, 6)

            Text(service.issueDescription ?? "\(service.priority.rawValue) Priority Request")
                .font(.system(size: 15, weight: .regular))
                .foregroundStyle(DT.textSec)
                .lineLimit(2)
                .padding(.bottom, 10)

            HStack(alignment: .center, spacing: 0) {
                Text(service.createdAt, style: .date)
                Text("  •  ")
                Text(daysText)
                    .foregroundStyle(statusColor)
            }
            .font(.system(size: 13, weight: .light))
            .foregroundStyle(DT.textTert)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(DT.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(DT.border.opacity(0.6), lineWidth: 1)
        )
    }
}

// MARK: - Inspection Card
struct InspectionCard: View {
    let inspection: Inspection

    private var daysText: String {
        let days = Calendar.current.dateComponents([.day], from: Date(), to: inspection.createdAt).day ?? 0
        if days == 0  { return "Today" }
        if days > 0   { return "In \(days)d" }
        return "\(abs(days))d ago"
    }

    private var statusIcon: String {
        switch inspection.status.lowercased() {
        case "pending": return "clock.fill"
        case "in_progress": return "wrench.fill"
        case "approved": return "checkmark.circle.fill"
        case "rejected": return "xmark.circle.fill"
        default: return "circle"
        }
    }
    
    private var statusColor: Color {
        switch inspection.status.lowercased() {
        case "pending": return DT.amber
        case "in_progress": return DT.teal
        case "approved": return DT.green
        case "rejected": return DT.red
        default: return .gray
        }
    }

    private var statusLabel: String {
        inspection.status
            .replacingOccurrences(of: "_", with: " ")
            .uppercased()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: 6) {
                Image(systemName: statusIcon)
                    .font(.system(size: 14))
                    .foregroundStyle(statusColor)

                Text(inspection.type.uppercased() + " TRIP INSPECTION")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(DT.teal)

                Spacer()

                HStack(spacing: 4) {
                    Circle().fill(statusColor).frame(width: 6, height: 6)
                    Text(statusLabel)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(DT.textPrimary)
                }
            }
            .padding(.bottom, 6)

            Text("Vehicle: \(inspection.vehicleName ?? inspection.vehicleId)")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(DT.textPrimary)
            
            if let driver = inspection.driverName {
                Text("Driver: \(driver)")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(DT.textSec)
                    .padding(.bottom, 2)
            }

            Text(inspection.issueSummaryText)
                .font(.system(size: 15, weight: .regular))
                .foregroundStyle(DT.textSec)
                .lineLimit(2)
                .padding(.top, 8)
                .padding(.bottom, 10)

            HStack(alignment: .center, spacing: 0) {
                Text(inspection.createdAt, style: .date)
                Text("  •  ")
                Text(daysText)
                    .foregroundStyle(statusColor)
            }
            .font(.system(size: 13, weight: .light))
            .foregroundStyle(DT.textTert)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(DT.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(DT.border.opacity(0.6), lineWidth: 1)
        )
    }
}

private extension Inspection {
    var issueSummaryText: String {
        let typeLabel = type.replacingOccurrences(of: "_", with: " ").capitalized
        return "\(typeLabel) inspection request"
    }
}

// MARK: - Filter Chip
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

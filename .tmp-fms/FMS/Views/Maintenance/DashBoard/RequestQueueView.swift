import SwiftUI

// MARK: - Models

enum RequestPriority: String, CaseIterable {
    case high   = "High"
    case medium = "Medium"
    case low    = "Low"

    var color: Color {
        switch self {
        case .high:   return MaintenanceTheme.priorityHigh
        case .medium: return MaintenanceTheme.priorityMedium
        case .low:    return MaintenanceTheme.priorityLow
        }
    }

    var icon: String {
        switch self {
        case .high:   return "exclamationmark.triangle.fill"
        case .medium: return "minus.circle.fill"
        case .low:    return "arrow.down.circle.fill"
        }
    }
}

struct MockMaintenanceRequest: Identifiable {
    let id = UUID()
    let vehicleID: String
    let driverName: String
    let issueDescription: String
    let priority: RequestPriority
    let timeReported: Date
}

let mockRequests: [MockMaintenanceRequest] = [
    MockMaintenanceRequest(vehicleID: "V-1042", driverName: "John Doe",     issueDescription: "Engine making rattling noise at high RPM",  priority: .high,   timeReported: Date().addingTimeInterval(-3600)),
    MockMaintenanceRequest(vehicleID: "V-2091", driverName: "Jane Smith",   issueDescription: "Brake pads worn — metal-on-metal contact",  priority: .high,   timeReported: Date().addingTimeInterval(-7200)),
    MockMaintenanceRequest(vehicleID: "V-3055", driverName: "Mike Johnson", issueDescription: "Scheduled oil change overdue by 2 weeks",   priority: .medium, timeReported: Date().addingTimeInterval(-86400)),
    MockMaintenanceRequest(vehicleID: "V-4011", driverName: "Sarah Connor", issueDescription: "AC system not cooling below 24°C",          priority: .low,    timeReported: Date().addingTimeInterval(-172800))
]

// MARK: - Request Queue View

struct RequestQueueView: View {
    @State private var selectedPriority: RequestPriority? = nil
    @State private var selectedRequest: MockMaintenanceRequest? = nil

    var filteredRequests: [MockMaintenanceRequest] {
        guard let p = selectedPriority else { return mockRequests }
        return mockRequests.filter { $0.priority == p }
    }

    var body: some View {
        VStack(spacing: 0) {

            // ── Filter Chips ─────────────────────────────────────────
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    PriorityChip(title: "All", color: Color(red: 0.10, green: 0.65, blue: 0.85),
                                 isSelected: selectedPriority == nil) { selectedPriority = nil }

                    ForEach(RequestPriority.allCases, id: \.self) { priority in
                        PriorityChip(
                            title: "", // Remove text
                            color: priority.color,
                            icon: nil, // Remove icon if any, just show color
                            isSelected: selectedPriority == priority
                        ) { selectedPriority = priority }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(Color(UIColor.systemBackground))
            .overlay(alignment: .bottom) { Divider() }

            // ── List ─────────────────────────────────────────────────
            ScrollView {
                LazyVStack(spacing: 14) {
                    ForEach(filteredRequests) { request in
                        RequestCard(request: request)
                            .onTapGesture { selectedRequest = request }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 16)
            }
        }
        .background(MaintenanceTheme.background.ignoresSafeArea())
        .sheet(item: $selectedRequest) { request in
            CreateWorkOrderScreen(request: request)
        }
    }
}

// MARK: - Priority Chip

struct PriorityChip: View {
    let title: String
    let color: Color
    var icon: String? = nil
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if title == "All" {
                    Text(title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(isSelected ? MaintenanceTheme.tealAccent : .primary)
                } else {
                    Circle()
                        .fill(color)
                        .frame(width: 8, height: 8)
                    
                    Text(title)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.primary)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(
                Capsule()
                    .fill(title == "All" ? (isSelected ? MaintenanceTheme.tealAccent.opacity(0.15) : Color(.systemBackground)) : Color(.secondarySystemBackground))
            )
            .overlay(
                Capsule()
                    .stroke(title == "All" && isSelected ? MaintenanceTheme.tealAccent.opacity(0.4) : Color.primary.opacity(0.1), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.03), radius: 4, x: 0, y: 2)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Request Card

struct RequestCard: View {
    let request: MockMaintenanceRequest

    var body: some View {
        MaintenanceAccentCard(accentColor: request.priority.color) {
            VStack(alignment: .leading, spacing: 10) {

                // Header row
                HStack(spacing: 8) {
                    IconBadge(systemName: "car.fill", color: MaintenanceTheme.tealAccent, size: 36)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(request.vehicleID)
                            .font(.headline)
                        Text(request.issueDescription)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }

                    Spacer()

                    MaintenanceStatusBadge(status: request.priority.rawValue, color: request.priority.color, showText: false)
                }

                // Footer row
                HStack {
                    Label(request.driverName, systemImage: "person.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Spacer()

                    Label(request.timeReported, systemImage: "clock.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

private func Label(_ text: String, systemImage: String) -> some View {
    HStack(spacing: 4) {
        Image(systemName: systemImage).font(.caption)
        Text(text).font(.caption)
    }
}

private func Label(_ date: Date, systemImage: String) -> some View {
    HStack(spacing: 4) {
        Image(systemName: systemImage).font(.caption)
        Text(date, style: .time).font(.caption)
    }
}

#Preview {
    RequestQueueView()
}

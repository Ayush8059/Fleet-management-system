import SwiftUI

// MARK: - Models

extension RequestPriority {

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

struct RequestQueueView: View {
    @State private var selectedPriority: RequestPriority? = nil
    @State private var selectedRequest: MaintenanceRequestModel? = nil
    @State private var requests: [MaintenanceRequestModel] = []

    var filteredRequests: [MaintenanceRequestModel] {
        let base = requests.filter { $0.status != "Assigned" }
        guard let p = selectedPriority else { return base }
        return base.filter { $0.priority.lowercased() == p.rawValue.lowercased() }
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
            .background(MaintenanceTheme.cardBackground)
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
        .onAppear {
            FirestoreService.shared.fetchMaintenanceRequests { fetched in
                self.requests = fetched
            }
        }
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
                        .foregroundStyle(isSelected ? MaintenanceTheme.tealAccent : MaintenanceTheme.textPrimary)
                } else {
                    Circle()
                        .fill(color)
                        .frame(width: 8, height: 8)
                    
                    Text(title)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(MaintenanceTheme.textPrimary)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(
                Capsule()
                    .fill(title == "All" ? (isSelected ? MaintenanceTheme.tealAccent.opacity(0.15) : MaintenanceTheme.cardBackground) : MaintenanceTheme.secondaryCard)
            )
            .overlay(
                Capsule()
                    .stroke(title == "All" && isSelected ? MaintenanceTheme.tealAccent.opacity(0.4) : MaintenanceTheme.border, lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.03), radius: 4, x: 0, y: 2)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Request Card

struct RequestCard: View {
    let request: MaintenanceRequestModel

    var requestPriority: RequestPriority {
        RequestPriority(rawValue: request.priority.capitalized) ?? .low
    }

    var body: some View {
        MaintenanceAccentCard(accentColor: requestPriority.color) {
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

                    MaintenanceStatusBadge(status: requestPriority.rawValue, color: requestPriority.color, showText: false)
                }

                // Footer row
                HStack {
                    Label(request.reportedBy, systemImage: "person.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Spacer()

                    Label(request.reportedAt, systemImage: "clock.fill")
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

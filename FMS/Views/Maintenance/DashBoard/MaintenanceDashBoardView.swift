import SwiftUI

// ─────────────────────────────────────────────────────────────
// MARK: - Design Tokens (Dual Theme)
// ─────────────────────────────────────────────────────────────

private enum DT {
    // Driver dashboard-matched adaptive palette
    static let bg = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.11, green: 0.11, blue: 0.12, alpha: 1.0)
            : UIColor.systemGroupedBackground
    })
    static let surface = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.16, green: 0.16, blue: 0.18, alpha: 1.0)
            : UIColor.white
    })
    static let surface2 = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.19, green: 0.19, blue: 0.21, alpha: 1.0)
            : UIColor.secondarySystemGroupedBackground
    })
    
    // Borders & Text
    static let border = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor.white.withAlphaComponent(0.10)
            : UIColor.black.withAlphaComponent(0.08)
    })
    static let textPrimary = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark ? .white : .black
    })
    static let textSec = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor.white.withAlphaComponent(0.60)
            : UIColor.black.withAlphaComponent(0.60)
    })
    static let textTert = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor.white.withAlphaComponent(0.45)
            : UIColor.black.withAlphaComponent(0.45)
    })

    // Accents
    static let teal        = Color(red: 0.10, green: 0.65, blue: 0.85)
    static let tealGlow    = Color(red: 0.10, green: 0.65, blue: 0.85).opacity(0.15)

    // Semantic Status Colors
    static let red         = Color.red
    static let amber       = Color.orange
    static let green       = Color.green
}

// ─────────────────────────────────────────────────────────────
// MARK: - Main View
// ─────────────────────────────────────────────────────────────

struct MaintenanceDashBoardView: View {
    @State private var selectedFilter: String = "All"
    @State private var selectedRequest: MaintenanceRequestModel? = nil
    @State private var requests: [MaintenanceRequestModel] = []
    @State private var showingInventory = false
    @State private var pendingRequestsCount = 0
    @State private var scheduledServicesCount = 0
    @State private var activeWorkOrdersCount = 0
    var fleetHealthScore: String {
        let totalFleet = 20 // Total trucks in your company
        let unhealthyCount = requests.filter { (RequestPriority(rawValue: $0.priority.capitalized) ?? .low) == .high }.count
        let percentage = (Double(totalFleet - unhealthyCount) / Double(totalFleet)) * 100
        return "\(Int(max(0, percentage)))%"
    }
    let filters = ["All", "High", "Medium", "Low"]

    var filtered: [MaintenanceRequestModel] {
        let base = requests.filter { $0.status != "Assigned" }
        return selectedFilter == "All"
            ? base
            : base.filter { ($0.priority.lowercased() == selectedFilter.lowercased()) }
    }

    var body: some View {
        ZStack {
            DT.bg.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {

                    // ── Page title ─────────────────────────────────────
                    // ── Page title ─────────────────────────────────────
                    HStack(alignment: .bottom) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("MAINTENANCE")
                                .font(.system(size: 11, weight: .semibold))
                                .tracking(3)
                                .foregroundStyle(DT.teal)

                            Text("Overview")
                                .font(.system(size: 34, weight: .bold))
                                .foregroundStyle(DT.textPrimary)
                        }
                        
                        Spacer()
                        
                        // THE INVENTORY BUTTON
                        Button {
                            showingInventory = true
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(DT.surface)
                                    .frame(width: 44, height: 44)
                                    .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 4)
                                    .overlay(
                                        Circle()
                                            .strokeBorder(DT.border.opacity(0.5), lineWidth: 1)
                                    )
                                
                                Image(systemName: "shippingbox.fill")
                                    .font(.system(size: 20, weight: .semibold))
                                    .foregroundStyle(DT.teal)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 24)


                    // ── Bento Grid ─────────────────────────────────────
                    BentoGrid(
                        pendingCount: pendingRequestsCount,
                        scheduledCount: scheduledServicesCount,
                        activeWOCount: activeWorkOrdersCount,
                        healthPercentage: fleetHealthScore
                    )
                        .padding(.horizontal, 20)
                        .padding(.bottom, 28)

                    // ── Section header ─────────────────────────────────
                    HStack(alignment: .bottom) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Request Queue")
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundStyle(DT.textPrimary)
                            Text("\(filtered.count) items pending")
                                .font(.system(size: 12))
                                .foregroundStyle(DT.textSec)
                        }
                        Spacer()
                        HStack(spacing: 5) {
                            Circle()
                                .fill(DT.teal)
                                .frame(width: 6, height: 6)
                                .shadow(color: DT.teal, radius: 4)
                            Text("Live")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(DT.teal)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 14)

                    // ── Filter row ─────────────────────────────────────
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(filters, id: \.self) { f in
                                FilterChip(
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

                    // ── Cards ──────────────────────────────────────────
                    LazyVStack(spacing: 12) {
                        ForEach(filtered) { req in
                            MaintenanceDashboardCard(request: req)
                                .onTapGesture { selectedRequest = req }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 48)
                }
            }
        }
        .onAppear {
            FirestoreService.shared.fetchMaintenanceRequests { fetched in
                self.requests = fetched
                self.pendingRequestsCount = fetched.filter { $0.status == "Pending" }.count
            }
            FirestoreService.shared.fetchScheduledServices { fetched in
                self.scheduledServicesCount = fetched.count
            }
            FirestoreService.shared.fetchWorkOrders { fetched in
                self.activeWorkOrdersCount = fetched.filter { $0.status == .active || $0.status == .inProgress || $0.status == .inspection }.count
            }
        }
        .sheet(item: $selectedRequest) { r in
            CreateWorkOrderScreen(request: r)
        }
        .sheet(isPresented: $showingInventory) {
                    InventoryView()
                }
    }

    func chipColor(_ f: String) -> Color {
        switch f {
        case "High":   return DT.red
        case "Medium": return DT.amber
        case "Low":    return DT.green
        default:       return DT.teal
        }
    }
}

// ─────────────────────────────────────────────────────────────
// MARK: - Bento Grid (2x2)
// ─────────────────────────────────────────────────────────────

private struct BentoGrid: View {
    let pendingCount: Int
    let scheduledCount: Int
    let activeWOCount: Int
    let healthPercentage: String
    var body: some View {
        let columns = [
            GridItem(.flexible(), spacing: 12),
            GridItem(.flexible(), spacing: 12)
        ]

        LazyVGrid(columns: columns, spacing: 12) {
            BentoStatCard(
                title: "Pending",
                value: "\(pendingCount)",
                subtitle: "Requests",
                icon: "tray.fill",
                color: DT.teal
            )
            BentoStatCard(
                title: "Scheduled",
                value: "\(scheduledCount)",
                subtitle: "Maintenance",
                icon: "calendar.badge.clock",
                color: DT.teal
            )
            BentoStatCard(
                title: "Work Orders",
                value: "\(activeWOCount)",
                subtitle: "Active",
                icon: "wrench.and.screwdriver.fill",
                color: DT.teal
            )
            BentoStatCard(
                title: "Fleet Health",
                value: "\(healthPercentage)",
                subtitle: "Operational",
                icon: "checkmark.shield.fill",
                color: DT.teal
            )
        }
    }
}

private struct BentoStatCard: View {
    let title: String
    let value: String
    let subtitle: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header: Title & Icon
            HStack(alignment: .top) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(DT.textSec)
                
                Spacer()
                
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(color.opacity(0.12))
                        .frame(width: 38, height: 38)
                    Image(systemName: icon)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(color)
                }
            }
            .padding(.bottom, 16)
            
            // Value
            Text(value)
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .foregroundStyle(DT.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .padding(.bottom, 8)
            
            // Subtitle
            Text(subtitle)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(DT.textTert)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(minHeight: 138, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(DT.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(DT.border, lineWidth: 1)
        )
    }
}

private struct BentoHeroTile: View {
    let value: String
    let label: String
    let icon: String
    let trend: String

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            // Surface Background
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(DT.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .strokeBorder(DT.border, lineWidth: 1)
                )

            VStack(alignment: .leading, spacing: 0) {
                // Top Row: Icon aligned Right
                HStack {
                    Spacer()
                    ZStack {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(DT.tealGlow)
                            .frame(width: 44, height: 44)
                        Image(systemName: icon)
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(DT.teal)
                    }
                }
                .padding(.top, 16)
                .padding(.trailing, 16)

                Spacer()

                // Big Number
                Text(value)
                    .font(.system(size: 58, weight: .bold, design: .rounded))
                    .foregroundStyle(DT.textPrimary)
                    .padding(.bottom, -2)

                // Label
                Text(label)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(DT.textSec)
                    .lineLimit(2)
                    .padding(.bottom, 16)

                // Trend Pill
                HStack(spacing: 4) {
                    Text(trend)
                        .font(.system(size: 12, weight: .bold))
                }
                .foregroundStyle(DT.teal)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(DT.tealGlow, in: Capsule())
                .padding(.bottom, 20)
            }
            .padding(.horizontal, 20)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 220)
    }
}

private struct BentoSmallTile: View {
    let value: String
    let label: String
    let icon: String
    let color: Color

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(DT.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(DT.border, lineWidth: 1)
                )

            HStack(alignment: .center, spacing: 16) {
                // Left Icon Box
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(color.opacity(0.15))
                        .frame(width: 44, height: 44)
                    Image(systemName: icon)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(color)
                }

                // Text Content
                VStack(alignment: .leading, spacing: 2) {
                    Text(value)
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(DT.textPrimary)
                    Text(label)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(DT.textSec)
                }
                
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .frame(height: 105)
    }
}

// ─────────────────────────────────────────────────────────────
// MARK: - Filter Chip
// ─────────────────────────────────────────────────────────────

private struct FilterChip: View {
    let label: String
    let selected: Bool
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if label == "All" {
                    Text(label)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(selected ? DT.teal : DT.textPrimary)
                } else {
                    Circle()
                        .fill(color)
                        .frame(width: 8, height: 8)
                    
                    Text(label)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(DT.textPrimary)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(
                Capsule()
                    .fill(label == "All" ? (selected ? DT.teal.opacity(0.15) : DT.surface) : DT.surface2)
            )
            .overlay(
                Capsule()
                    .stroke(label == "All" && selected ? DT.teal.opacity(0.4) : DT.border.opacity(0.6), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.03), radius: 4, x: 0, y: 2)
        }
        .buttonStyle(.plain)
    }
}

// ─────────────────────────────────────────────────────────────
// MARK: - Request Card
// ─────────────────────────────────────────────────────────────

private struct MaintenanceDashboardCard: View {
    let request: MaintenanceRequestModel

    private var pc: Color {
        switch (RequestPriority(rawValue: request.priority.capitalized) ?? .low) {
        case .high:   return DT.red
        case .medium: return DT.amber
        case .low:    return DT.green
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            
            // Row 1: Title (Icon + ID) & Priority
            HStack(alignment: .center, spacing: 6) {
                // Secondary inline icon
                Image(systemName: "car.fill")
                    .font(.system(size: 14))
                    .foregroundStyle(DT.teal)
                
                // Bold Title
                Text(request.vehicleID)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(DT.textPrimary)
                
                Spacer()
                
                // Dot Priority + Arrow Affordance
                HStack(spacing: 4) {
                    Circle().fill(pc).frame(width: 8, height: 8)
                    
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(DT.textSec)
                        .padding(.leading, 2)
                }
            }
            .padding(.bottom, 6) // Title -> Issue
            
            // Row 2: Issue Description
            Text(request.issueDescription)
                .font(.system(size: 15, weight: .regular))
                .foregroundStyle(DT.textSec)
                .lineLimit(2)
                .padding(.bottom, 10) // Issue -> Meta
            
            // Row 3: Meta Footer
            HStack(alignment: .center, spacing: 0) {
                Text("\(request.reportedBy)")
                Text("  •  ")
                Text(request.reportedAt, style: .time)
            }
            .font(.system(size: 13, weight: .light))
            .foregroundStyle(DT.textTert)
        }
        .padding(16) // Dense card padding
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(DT.surface)
        )
        // Subtle shadow and stroke for structure
        .shadow(color: Color.black.opacity(0.03), radius: 8, x: 0, y: 2)
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(DT.border.opacity(0.6), lineWidth: 1)
        )
        // Tap scaling animation (no DragGesture to avoid swallowing taps)
        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

// ─────────────────────────────────────────────────────────────
// MARK: - Preview
// ─────────────────────────────────────────────────────────────

#Preview {
    Text("Preview Disabled")
}

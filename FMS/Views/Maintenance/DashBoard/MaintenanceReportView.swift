import SwiftUI

struct MaintenanceReportView: View {
    let order: WorkOrder
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            ZStack {
                MaintenanceTheme.background.ignoresSafeArea()
                
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 24) {
                        
                        // ── Header Section ─────────────────────────────
                        MaintenanceGlassCard {
                            VStack(alignment: .leading, spacing: 16) {
                                HStack(spacing: 14) {
                                    IconBadge(systemName: "checkmark.seal.fill",
                                              color: MaintenanceTheme.statusCompleted, size: 48)
                                    
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(order.vehicleName)
                                            .font(.title2.weight(.bold))
                                        Text("Completion Report")
                                            .font(.subheadline)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    MaintenanceStatusBadge(status: "COMPLETED", color: MaintenanceTheme.statusCompleted)
                                }
                                
                                Divider()
                                
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("COMPLETED ON")
                                            .font(.caption2.weight(.bold))
                                            .foregroundStyle(.secondary)
                                        Text(order.completedAt?.formatted(date: .abbreviated, time: .shortened) ?? "N/A")
                                            .font(.subheadline.weight(.semibold))
                                    }
                                    Spacer()
                                    VStack(alignment: .trailing, spacing: 4) {
                                        Text("PRIORITY")
                                            .font(.caption2.weight(.bold))
                                            .foregroundStyle(.secondary)
                                        Text(order.priority.rawValue.uppercased())
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(order.priority.color)
                                    }
                                }
                            }
                        }
                        
                        // ── Service Summary ────────────────────────────
                        VStack(alignment: .leading, spacing: 12) {
                            Text("SERVICE SUMMARY")
                                .font(.system(size: 13, weight: .bold))
                                .tracking(1)
                                .foregroundStyle(.secondary)
                                .padding(.leading, 4)
                            
                            MaintenanceGlassCard {
                                VStack(alignment: .leading, spacing: 16) {
                                    DetailRow(label: "Issue Reported", value: order.issueSummary, icon: "exclamationmark.triangle.fill", color: MaintenanceTheme.tealAccent)
                                    Divider()
                                    DetailRow(label: "Cause Identified", value: (order.causeIdentified ?? false) ? "Yes" : "No", icon: "magnifyingglass", color: MaintenanceTheme.tealAccent)
                                    Divider()
                                    DetailRow(label: "Parts Checked", value: (order.partsChecked ?? false) ? "Verified" : "Pending/None", icon: "shippingbox.fill", color: MaintenanceTheme.tealAccent)
                                }
                            }
                        }
                        
                        // ── Photos Section ─────────────────────────────
                        if order.beforeImage != nil || order.afterImage != nil {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("WORK PHOTOS")
                                    .font(.system(size: 13, weight: .bold))
                                    .tracking(1)
                                    .foregroundStyle(.secondary)
                                    .padding(.leading, 4)
                                
                                HStack(spacing: 12) {
                                    if let before = order.beforeImage {
                                        PhotoCard(image: before, label: "BEFORE")
                                    }
                                    if let after = order.afterImage {
                                        PhotoCard(image: after, label: "AFTER")
                                    }
                                }
                            }
                        }
                        
                        // ── Repair Notes ───────────────────────────────
                        VStack(alignment: .leading, spacing: 12) {
                            Text("REPAIR NOTES")
                                .font(.system(size: 13, weight: .bold))
                                .tracking(1)
                                .foregroundStyle(.secondary)
                                .padding(.leading, 4)
                            
                            MaintenanceGlassCard {
                                Text(order.repairNotes?.isEmpty == false ? order.repairNotes! : "No notes provided.")
                                    .font(.body)
                                    .foregroundStyle(MaintenanceTheme.textPrimary)
                                    .padding(.vertical, 4)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                        
                        // ── Export Section ─────────────────────────────
                        ShareLink(item: generateReportText()) {
                            Label("Export Maintenance Report", systemImage: "square.and.arrow.up.fill")
                                .font(.headline)
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(MaintenanceTheme.tealAccent, in: RoundedRectangle(cornerRadius: 16))
                                .shadow(color: MaintenanceTheme.tealAccent.opacity(0.3), radius: 10, y: 5)
                        }
                        .padding(.top, 8)
                        
                    }
                    .padding(20)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
    
    private func generateReportText() -> String {
        """
        MAINTENANCE COMPLETION REPORT
        -----------------------------
        Vehicle: \(order.vehicleName)
        Status: Completed
        Priority: \(order.priority.rawValue)
        Completed On: \(order.completedAt?.formatted() ?? "N/A")
        
        ISSUE SUMMARY:
        \(order.issueSummary)
        
        REPAIR DETAILS:
        - Cause Identified: \((order.causeIdentified ?? false) ? "Yes" : "No")
        - Parts Checked: \((order.partsChecked ?? false) ? "Yes" : "No")
        - Photos Captured: \((order.beforeImage != nil || order.afterImage != nil) ? "Yes (Before/After attached)" : "No")
        
        REPAIR NOTES:
        \(order.repairNotes ?? "No notes provided.")
        
        -----------------------------
        Generated by FMS Maintenance
        """
    }
}

// MARK: - Photo Card Subview

private struct PhotoCard: View {
    let image: UIImage
    let label: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(uiImage: image)
                .resizable()
                .aspectRatio(4/3, contentMode: .fill)
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.white.opacity(0.1), lineWidth: 1))
            
            Text(label)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(.secondary)
                .padding(.leading, 4)
        }
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    MaintenanceReportView(order: WorkOrder(
        vehicleID: "V-102",
        vehicleName: "Tesla Model 3",
        issueSummary: "Brake pads making screeching noise and vibration at high speeds.",
        priority: .high,
        status: .completed,
        assignedPersonnelID: "uid_123",
        repairNotes: "Replaced front brake pads and resurfaced rotors. Vibration resolved.",
        completedAt: Date(),
        causeIdentified: true,
        partsChecked: true
    ))
}

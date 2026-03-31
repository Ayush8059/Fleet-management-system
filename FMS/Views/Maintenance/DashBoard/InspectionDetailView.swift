import SwiftUI

struct InspectionDetailView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var viewModel: MaintenanceViewModel
    
    let inspection: Inspection
    
    @State private var checklist: [ChecklistItem] = []
    @State private var notes: String = ""
    @State private var isSubmitting = false
    
    init(inspection: Inspection) {
        self.inspection = inspection
        _checklist = State(initialValue: inspection.checklist)
        _notes = State(initialValue: inspection.notes)
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                MaintenanceTheme.background.ignoresSafeArea()
                
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        
                        // Header Info
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(inspection.type.uppercased() + " TRIP INSPECTION")
                                    .font(.caption.bold())
                                    .foregroundColor(MaintenanceTheme.tealAccent)
                                Spacer()
                                InspectionStatusBadge(status: inspection.status)
                            }
                            
                            Text("Vehicle: \(inspection.vehicleName ?? inspection.vehicleId)")
                                .font(.title3.bold())
                                .foregroundColor(MaintenanceTheme.textPrimary)
                            
                            if let driver = inspection.driverName {
                                Text("Driver Assigned: \(driver)")
                                    .font(.subheadline.bold())
                                    .foregroundColor(MaintenanceTheme.textSecondary)
                            }
                        }
                        .padding()
                        .background(MaintenanceTheme.cardBackground)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(MaintenanceTheme.border, lineWidth: 1)
                        )
                        .cornerRadius(12)
                        
                        // Checklist Section
                        VStack(alignment: .leading, spacing: 12) {
                            Text("CHECKLIST")
                                .font(.caption.bold())
                                .foregroundColor(MaintenanceTheme.textSecondary)
                            
                            ForEach(checklist.indices, id: \.self) { index in
                                HStack {
                                    Text(checklist[index].item)
                                        .font(.body)
                                        .foregroundColor(MaintenanceTheme.textPrimary)
                                    Spacer()
                                    
                                    Picker("Status", selection: $checklist[index].status) {
                                        Text("OK").tag("ok")
                                        Text("Issue").tag("issue")
                                    }
                                    .pickerStyle(.segmented)
                                    .frame(width: 120)
                                }
                                .padding()
                                .background(MaintenanceTheme.cardBackground)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(MaintenanceTheme.border, lineWidth: 1)
                                )
                                .cornerRadius(8)
                            }
                        }
                        
                        // Notes Section
                        VStack(alignment: .leading, spacing: 10) {
                            Text("NOTES")
                                .font(.caption.bold())
                                .foregroundColor(MaintenanceTheme.textSecondary)
                            
                            TextField("Enter any observations...", text: $notes, axis: .vertical)
                                .lineLimit(3...6)
                                .padding()
                                .background(MaintenanceTheme.cardBackground)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(MaintenanceTheme.border, lineWidth: 1)
                                )
                                .cornerRadius(8)
                        }
                        
                        if inspection.status == "pending" || inspection.status == "in_progress" {
                            HStack(spacing: 16) {
                                Button(action: {
                                    submitAction(status: "rejected")
                                }) {
                                    Text("Reject")
                                        .font(.headline)
                                        .foregroundColor(.white)
                                        .frame(maxWidth: .infinity)
                                        .padding()
                                        .background(Color.red)
                                        .cornerRadius(12)
                                }
                                
                                Button(action: {
                                    submitAction(status: "approved")
                                }) {
                                    Text("Approve")
                                        .font(.headline)
                                        .foregroundColor(.white)
                                        .frame(maxWidth: .infinity)
                                        .padding()
                                        .background(Color.green)
                                        .cornerRadius(12)
                                }
                            }
                        }
                    }
                    .padding()
                }
                
                if isSubmitting {
                    Color.black.opacity(0.15).ignoresSafeArea()
                    ProgressView()
                }
            }
            .navigationTitle("Inspection Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
    
    private func submitAction(status: String) {
        isSubmitting = true
        viewModel.updateInspectionStatus(
            inspectionID: inspection.id,
            tripID: inspection.tripId,
            status: status,
            checklist: checklist
        ) {
            isSubmitting = false
            dismiss()
        }
    }
}

struct InspectionStatusBadge: View {
    let status: String
    
    var color: Color {
        switch status.lowercased() {
        case "approved": return .green
        case "rejected": return .red
        case "pending": return .orange
        case "in_progress": return .blue
        default: return .gray
        }
    }
    
    var body: some View {
        Text(status.uppercased())
            .font(.caption2.bold())
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color.opacity(0.12))
            .foregroundColor(color)
            .clipShape(Capsule())
    }
}

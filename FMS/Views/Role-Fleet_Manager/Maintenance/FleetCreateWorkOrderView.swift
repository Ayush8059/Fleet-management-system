//
//  FleetCreateWorkOrderView.swift
//  FMS
//
//  Create Work Order screen accessible from Fleet Manager.
//  Supports vehicle selection, auto/manual personnel assignment, priority, and estimated time.
//

import SwiftUI

struct FleetCreateWorkOrderView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var maintenanceVM = MaintenanceViewModel()
    @StateObject private var vehicleVM = VehicleViewModel()
    
    @State private var selectedVehicleID: String = ""
    @State private var selectedPersonnelID: String = ""
    @State private var selectedPriority: RequestPriority = .medium
    @State private var estimatedTime: String = "TBD"
    @State private var manualOverride: Bool = false
    @State private var showSuccess: Bool = false
    @State private var isSaving: Bool = false
    
    private let accent = Color(red: 0.10, green: 0.65, blue: 0.85)
    
    private var selectedVehicle: Vehicle? {
        vehicleVM.vehicles.first(where: { $0.id.uuidString == selectedVehicleID })
    }
    
    private var autoAssignedPersonnel: MaintenancePersonnel? {
        maintenanceVM.autoAssignPersonnel()
    }
    
    private var effectivePersonnelID: String {
        if manualOverride && !selectedPersonnelID.isEmpty {
            return selectedPersonnelID
        }
        return autoAssignedPersonnel?.id ?? ""
    }
    
    private var effectivePersonnelName: String {
        if manualOverride {
            return maintenanceVM.personnelList.first(where: { $0.id == selectedPersonnelID })?.name ?? "Unknown"
        }
        return autoAssignedPersonnel?.name ?? "Auto-assigning..."
    }
    
    private var isFormValid: Bool {
        !selectedVehicleID.isEmpty && !effectivePersonnelID.isEmpty
    }
    
    var body: some View {
        NavigationView {
            Form {
                // Vehicle Selection
                Section(header: Text("Vehicle").bold()) {
                    if vehicleVM.vehicles.isEmpty {
                        Text("No vehicles available")
                            .foregroundStyle(.secondary)
                    } else {
                        Picker("Select Vehicle", selection: $selectedVehicleID) {
                            Text("Choose...").tag("")
                            ForEach(vehicleVM.vehicles) { vehicle in
                                Text("\(vehicle.vehicleName) (\(vehicle.vehicleType.rawValue))")
                                    .tag(vehicle.id.uuidString)
                            }
                        }
                        .pickerStyle(MenuPickerStyle())
                    }
                    
                    if let vehicle = selectedVehicle {
                        HStack {
                            Text("Type")
                            Spacer()
                            Text(vehicle.vehicleType.rawValue)
                                .foregroundStyle(.secondary)
                        }
                        HStack {
                            Text("Current Status")
                            Spacer()
                            StatusBadgeView(status: vehicle.status.rawValue)
                        }
                    }
                }
                
                // Personnel Assignment
                Section(header: Text("Maintenance Personnel").bold()) {
                    if !manualOverride {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Auto-Assigned")
                                    .font(.subheadline.weight(.medium))
                                Text(effectivePersonnelName)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "sparkles")
                                .foregroundStyle(accent)
                        }
                    }
                    
                    Toggle("Manual Override", isOn: $manualOverride)
                        .tint(accent)
                    
                    if manualOverride {
                        if maintenanceVM.personnelList.isEmpty {
                            Text("No personnel available")
                                .foregroundStyle(.secondary)
                        } else {
                            Picker("Select Personnel", selection: $selectedPersonnelID) {
                                Text("Choose...").tag("")
                                ForEach(maintenanceVM.personnelList) { person in
                                    Text("\(person.name) (\(person.assignedRequests) tasks)")
                                        .tag(person.id)
                                }
                            }
                            .pickerStyle(MenuPickerStyle())
                        }
                    }
                }
                
                // Priority & Estimated Time
                Section(header: Text("Details").bold()) {
                    Picker("Priority", selection: $selectedPriority) {
                        ForEach(RequestPriority.allCases, id: \.self) { priority in
                            HStack {
                                Circle()
                                    .fill(priorityColor(priority))
                                    .frame(width: 8, height: 8)
                                Text(priority.rawValue)
                            }
                            .tag(priority)
                        }
                    }
                }
                
                // Summary
                if isFormValid {
                    Section(header: Text("Summary").bold()) {
                        HStack {
                            Text("Vehicle")
                            Spacer()
                            Text(selectedVehicle?.vehicleName ?? "—")
                                .foregroundStyle(.secondary)
                        }
                        HStack {
                            Text("Personnel")
                            Spacer()
                            Text(effectivePersonnelName)
                                .foregroundStyle(.secondary)
                        }
                        HStack {
                            Text("Priority")
                            Spacer()
                            PriorityBadgeView(priority: selectedPriority.rawValue)
                        }
                    }
                }
            }
            .navigationTitle("Create Work Order")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if isSaving {
                        ProgressView()
                    } else {
                        Button("Create") {
                            saveWorkOrder()
                        }
                        .disabled(!isFormValid)
                        .fontWeight(.semibold)
                    }
                }
            }
            .alert("Work Order Created", isPresented: $showSuccess) {
                Button("OK") { dismiss() }
            } message: {
                Text("The work order has been created and assigned to \(effectivePersonnelName).")
            }
            .onAppear {
                vehicleVM.fetchVehicles()
                maintenanceVM.fetchMaintenancePersonnel()
            }
        }
    }
    
    private func saveWorkOrder() {
        isSaving = true
        
        print("====== DEBUG CHECKLIST ======")
        print("-> CREATING WORK ORDER ASSIGNED TO: \(effectivePersonnelID)")
        
        maintenanceVM.createAssignment(
            vehicleID: selectedVehicleID,
            vehicleName: selectedVehicle?.vehicleName ?? "",
            personnelID: effectivePersonnelID,
            personnelName: effectivePersonnelName,
            priority: selectedPriority,
            estimatedTime: estimatedTime
        ) { success in
            DispatchQueue.main.async {
                isSaving = false
                if success {
                    showSuccess = true
                }
            }
        }
    }
    
    private func priorityColor(_ priority: RequestPriority) -> Color {
        switch priority {
        case .high: return .red
        case .medium: return .orange
        case .low: return .green
        }
    }
}

#Preview {
    FleetCreateWorkOrderView()
}

//
//  Vehicle Details.swift
//  FMS
//
//  Created by MainAdmin on 25/02/25.
//

import SwiftUI

//import SwiftUI

struct VehicleDetailsView: View {
    var vehicle: Vehicle
    @Binding var showEditVehicle: Bool
    @Binding var selectedVehicle: Vehicle?

    @State private var latestOdometerReading: OdometerReading?
    @State private var isLoadingOdometer: Bool = true
    @State private var showMaintenanceAlert: Bool = false
    @State private var workOrders: [WorkOrder] = []
    @State private var inspections: [Inspection] = []
    @State private var showDeleteAlert = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(vehicle.vehicleName)
                                .font(.headline)
                                .foregroundStyle(.primary)
                            Text(vehicle.vin)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        statusBadge(for: vehicle.status)
                    }

                    LabeledContent("Type") {
                        Text(vehicle.vehicleType.rawValue)
                            .foregroundStyle(.primary)
                    }
                    LabeledContent("Total Trips") {
                        Text(vehicle.totalTrips)
                            .foregroundStyle(.primary)
                    }
                    LabeledContent("Odometer") {
                        if isLoadingOdometer {
                            ProgressView()
                        } else if let reading = latestOdometerReading {
                            Text("\(reading.readingKm) km")
                                .foregroundStyle(.primary)
                        } else {
                            Text("No readings yet")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(.vertical, 4)
            }

            Section("Technical Details") {
                LabeledContent("Engine Number") {
                    Text(String(vehicle.engineNumber))
                        .foregroundStyle(.primary)
                }
                LabeledContent("Chassis Number") {
                    Text(String(vehicle.chassisNumber))
                        .foregroundStyle(.primary)
                }
                LabeledContent("Manufacture Year") {
                    Text(String(vehicle.year))
                        .foregroundStyle(.primary)
                }
                LabeledContent("VIN") {
                    Text(vehicle.vin)
                        .foregroundStyle(.primary)
                }
                LabeledContent("Last Maintenance At") {
                    Text("\(vehicle.lastMaintenanceKm) km")
                        .foregroundStyle(.primary)
                }
            }

            Section("Expiry & Compliance") {
                LabeledContent("RC Expiry") {
                    Text(vehicle.rcExpiryDate.formatted(date: .numeric, time: .omitted))
                        .foregroundStyle(.primary)
                }
                LabeledContent("Insurance") {
                    Text(vehicle.insuranceExpiryDate.formatted(date: .numeric, time: .omitted))
                        .foregroundStyle(.primary)
                }
                LabeledContent("Pollution") {
                    Text(vehicle.pollutionExpiryDate.formatted(date: .numeric, time: .omitted))
                        .foregroundStyle(.primary)
                }
                LabeledContent("Permit") {
                    Text(vehicle.permitExpiryDate.formatted(date: .numeric, time: .omitted))
                        .foregroundStyle(.primary)
                }
            }

            Section("Maintenance History") {
                if workOrders.isEmpty {
                    Text("No maintenance history found")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(workOrders.sorted(by: { $0.createdAt > $1.createdAt })) { order in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(order.issueSummary)
                                    .font(.subheadline.bold())
                                Spacer()
                                Text(order.status.rawValue.capitalized)
                                    .font(.caption)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 2)
                                    .background(order.status == .completed ? Color.green.opacity(0.1) : Color.blue.opacity(0.1))
                                    .cornerRadius(4)
                            }
                            Text(order.createdAt.formatted(date: .long, time: .omitted))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }

            inspectionReportsSection

            Section {
                Button(role: .destructive) {
                    showDeleteAlert = true
                } label: {
                    HStack {
                        Spacer()
                        Image(systemName: "trash.fill")
                        Text("Delete Vehicle")
                        Spacer()
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(AppColors.screenBackground(for: colorScheme))
        .navigationTitle("Vehicle Details")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(false)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Edit") {
                    selectedVehicle = vehicle
                    showEditVehicle = true
                }
            }
        }
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarBackground(AppColors.screenBackground(for: colorScheme), for: .navigationBar)
        .toolbar(.visible, for: .navigationBar)
        .onAppear {
            fetchOdometerAndCheckMaintenance()
            fetchHistory()
        }
        .alert("Maintenance Required", isPresented: $showMaintenanceAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("This vehicle has exceeded the 5,000 km service interval. A maintenance request has been automatically created.")
        }
        .alert("Delete Vehicle?", isPresented: $showDeleteAlert) {
            Button("Delete", role: .destructive) {
                deleteVehicle()
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("This will remove the vehicle from your active fleet. It can be restored by an administrator if needed.")
        }
    }
    
    @ViewBuilder
    private var inspectionReportsSection: some View {
        Section("Inspection Reports") {
            if inspections.isEmpty {
                Text("No inspection reports found")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(inspections.sorted(by: { $0.createdAt > $1.createdAt })) { inspection in
                    inspectionRow(inspection)
                }
            }
        }
    }
    
    @ViewBuilder
    private func inspectionRow(_ inspection: Inspection) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(inspection.type.capitalized + " Trip")
                    .font(.subheadline.bold())
                Spacer()
                Text(inspection.status.capitalized)
                    .font(.caption)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(inspectionStatusColor(inspection.status))
                    .cornerRadius(4)
            }
            Text(inspection.createdAt.formatted(date: .long, time: .shortened))
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
    
    private func inspectionStatusColor(_ status: String) -> Color {
        switch status {
        case "approved": return .green
        case "rejected": return .red
        default: return .orange
        }
    }

    private func fetchHistory() {
        FirestoreService.shared.fetchWorkOrders(vehicleID: vehicle.id.uuidString) { orders in
            self.workOrders = orders
        }
        FirestoreService.shared.fetchInspections(vehicleID: vehicle.id.uuidString) { insps in
            self.inspections = insps
        }
    }

    private func deleteVehicle() {
        FirestoreService.shared.deleteVehicle(vehicleID: vehicle.id.uuidString) { success, _ in
            if success {
                DispatchQueue.main.async {
                    dismiss()
                }
            }
        }
    }

    private func fetchOdometerAndCheckMaintenance() {
        isLoadingOdometer = true
        FirestoreService.shared.fetchLatestOdometerReading(vehicleID: vehicle.id.uuidString) { reading in
            DispatchQueue.main.async {
                self.latestOdometerReading = reading
                self.isLoadingOdometer = false

                // Trigger auto-maintenance check if we have a reading
                if let reading = reading {
                    FirestoreService.shared.checkAndScheduleMaintenance(
                        vehicleID: vehicle.id.uuidString,
                        vehicleName: vehicle.vehicleName,
                        currentKm: reading.readingKm
                    ) { wasScheduled in
                        DispatchQueue.main.async {
                            if wasScheduled {
                                self.showMaintenanceAlert = true
                            }
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Helpers
extension VehicleDetailsView {
    @ViewBuilder
    func statusBadge(for status: VehicleStatus) -> some View {
        let (text, color): (String, Color) = {
            switch status {
            case .available: return ("Available", .green)
            case .onTrip: return ("In Use", .blue)
            case .inMaintenance: return ("Maintenance", .orange)
            }
        }()

        Text(text)
            .font(.caption2.bold())
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(color.opacity(0.2))
            .clipShape(Capsule())
            .foregroundStyle(color)
    }
}


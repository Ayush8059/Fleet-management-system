//
//  DriverDetailView.swift
//  FMS
//
//  Created by Vanshika on 21/02/25.
//

import SwiftUI

struct DriverDetailsView: View {
    @ObservedObject var driverViewModel = DriverViewModel()
    var selectedDriver: Driver?
    @State private var showingEditDriver = false
    
    // Dynamic Stats
    @State private var dynamicTotalTrips: Int = 0
    @State private var dynamicDistance: String = ""
    @State private var completedTrips: Int = 0
    @State private var rejectedTrips: Int = 0
    @State private var acceptanceRate: Double = 0
    @State private var avgCompletionTime: TimeInterval = 0
    @State private var showDeleteAlert = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let driver = selectedDriver ?? Driver(
            id: UUID().uuidString,
            name: "Unknown",
            age: "22",
            address: "Unknown",
            mobileNumber: "1234567890",
            driverStatus: .available,
            email: "driver@gmail.com",
            licenseID: "2343343443",
            vehicleType: [.car, .truck],
            experienceInYears: 22,
            istanceTraveled: "22 km"
        )

        List {
            Section {
                HStack(alignment: .top, spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color(.secondarySystemGroupedBackground))
                            .frame(width: 72, height: 72)

                        Image(systemName: "person.fill")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 42, height: 42)
                            .foregroundStyle(.secondary)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text(driver.licenseID)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(driver.name)
                            .font(.headline)
                            .foregroundStyle(.primary)
                    }

                    Spacer()

                    Text(driver.driverStatus == .available ? "Available" : (driver.driverStatus == .on_trip ? "On Trip" : "Off Duty"))
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(driver.driverStatus == .available ? Color.green.opacity(0.2) : (driver.driverStatus == .on_trip ? Color.orange.opacity(0.2) : Color.red.opacity(0.2)))
                        .clipShape(Capsule())
                        .foregroundStyle(driver.driverStatus == .available ? Color.green : (driver.driverStatus == .on_trip ? Color.orange : Color.red))
                }
                .padding(.vertical, 4)
            }

            Section("Performance") {
                LabeledContent("Experience") {
                    Text("\(driver.experienceInYears) years")
                        .foregroundStyle(.primary)
                }
                LabeledContent("Total Assigned") {
                    Text(String(dynamicTotalTrips))
                        .foregroundStyle(.primary)
                }
                LabeledContent("Completed Trips") {
                    Text(String(completedTrips))
                        .foregroundStyle(.green)
                }
                LabeledContent("Rejected Trips") {
                    Text(String(rejectedTrips))
                        .foregroundStyle(.red)
                }
                LabeledContent("Acceptance Rate") {
                    Text(String(format: "%.1f%%", acceptanceRate))
                        .foregroundStyle(acceptanceRate > 80 ? .green : .orange)
                }
                LabeledContent("Avg. Trip Duration") {
                    Text(formatDuration(avgCompletionTime))
                        .foregroundStyle(.primary)
                }
                LabeledContent("Distance Covered") {
                    Text(dynamicDistance)
                        .foregroundStyle(.primary)
                }
            }

            Section("Contact") {
                LabeledContent("Phone") {
                    Text(driver.mobileNumber)
                        .foregroundStyle(.primary)
                }
                LabeledContent("Email") {
                    Text(driver.email)
                        .foregroundStyle(.primary)
                }
                LabeledContent("Address") {
                    Text(driver.address)
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.trailing)
                }
            }

            Section("Vehicle") {
                ForEach(driver.vehicleType, id: \.self) { vehicle in
                    Text(vehicle.rawValue.capitalized)
                        .foregroundStyle(.primary)
                }
            }

            Section {
                Button(role: .destructive) {
                    showDeleteAlert = true
                } label: {
                    HStack {
                        Spacer()
                        Image(systemName: "trash.fill")
                        Text("Delete Driver")
                        Spacer()
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(AppColors.screenBackground(for: colorScheme))
        .navigationTitle("Driver Details")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(false)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Edit") {
                    showingEditDriver = true
                }
            }
        }
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarBackground(AppColors.screenBackground(for: colorScheme), for: .navigationBar)
        .toolbar(.visible, for: .navigationBar)
        .sheet(isPresented: $showingEditDriver) {
            AddEditDriverView(viewModel: driverViewModel, driver: driver)
        }
        .onAppear {
            fetchDriverStats(for: driver.id)
        }
        .alert("Delete Driver?", isPresented: $showDeleteAlert) {
            Button("Delete", role: .destructive) {
                deleteDriver(driverID: driver.id)
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("This will remove the driver from your active staff. They can be restored by an administrator if needed.")
        }
    }
    
    private func deleteDriver(driverID: String) {
        FirestoreService.shared.deleteDriver(driverID: driverID) { success, _ in
            if success {
                DispatchQueue.main.async {
                    dismiss()
                }
            }
        }
    }
    
    private func fetchDriverStats(for driverID: String) {
        FirestoreService.shared.fetchDriverTrips(driverID: driverID) { trips in
            let completed = trips.filter { $0.status.lowercased() == "completed" }
            let rejected = trips.filter { $0.status.lowercased() == "rejected" || $0.status.lowercased() == "declined" }
            let totalAssigned = trips.count
            
            let rate = totalAssigned > 0 ? Double(totalAssigned - rejected.count) / Double(totalAssigned) * 100 : 0
            
            // Average completion time
            let completionTimes = completed.compactMap { trip -> TimeInterval? in
                return trip.endDate.timeIntervalSince(trip.startDate)
            }
            let avgTime = completionTimes.isEmpty ? 0 : completionTimes.reduce(0, +) / Double(completionTimes.count)
            
            let totalDist = completed.compactMap { trip -> Double in
                let cleanDist = trip.distance.replacingOccurrences(of: " km", with: "").trimmingCharacters(in: .whitespaces)
                return Double(cleanDist) ?? 0.0
            }.reduce(0, +)
            
            DispatchQueue.main.async {
                self.dynamicTotalTrips = totalAssigned
                self.dynamicDistance = String(format: "%.1f km", totalDist)
                self.completedTrips = completed.count
                self.rejectedTrips = rejected.count
                self.acceptanceRate = rate
                self.avgCompletionTime = avgTime
            }
        }
    }

    private func formatDuration(_ seconds: TimeInterval) -> String {
        if seconds == 0 { return "—" }
        let mins = Int(seconds / 60)
        let hrs = mins / 60
        let rmin = mins % 60
        if hrs > 0 {
            return rmin > 0 ? "\(hrs)h \(rmin)m" : "\(hrs)h"
        }
        return "\(rmin)m"
    }
}

// MARK: - Preview
struct DriverDetailsView_Previews: PreviewProvider {
    static var previews: some View {
        DriverDetailsView(selectedDriver: Driver(
            id: UUID().uuidString,
            name: "John Doe",
            age: "30",
            address: "123 Main St, Los Angeles, CA",
            mobileNumber: "9876543210",
            driverStatus: .available,
            email: "johndoe@example.com",
            licenseID: "123456789",
            vehicleType: [.car, .truck],
            experienceInYears: 5,
            istanceTraveled: "5000 km"
        ))
    }
}





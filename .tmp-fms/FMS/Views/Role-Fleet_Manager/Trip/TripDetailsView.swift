import SwiftUI
import MapKit

struct TripDetailsView: View {
    
    let trip: Trip
    
    @StateObject private var vehicleViewModel = VehicleViewModel()
    @StateObject private var driverViewModel = DriverViewModel()
    
    @State private var vehicleName: String = "Loading..."
    @State private var driverName: String = "Loading..."
    
    @State private var showEditSheet = false
    @State private var needsRefresh = false
    
    var body: some View {
        
        ZStack {
            
            Color(.systemGroupedBackground)
                .ignoresSafeArea()
            
            ScrollView {
                
                VStack(spacing: 20) {
                    
                    RouteMapView(startAddress: trip.startLocation, endAddress: trip.endLocation)
                        .frame(height: 260)
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                        .padding(.horizontal)
                    
                    
                    GlassCardView {
                        
                        VStack(alignment: .leading, spacing: 12) {
                            
                            HStack {
                                Image(systemName: "location.fill")
                                    .foregroundStyle(.blue)
                                
                                Text("\(trip.startLocation) → \(trip.endLocation)")
                                    .font(.headline)
                                
                                Spacer()
                            }
                            
                            Divider()
                            
                            HStack {
                                
                                VStack(alignment: .leading) {
                                    Text("Departure")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    
                                    Text(formattedDate(trip.startDate))
                                        .font(.subheadline)
                                }
                                
                                Spacer()
                                
                                VStack(alignment: .trailing) {
                                    Text("ETA")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    
                                    Text(trip.eta)
                                        .font(.subheadline)
                                }
                            }
                        }
                    }
                    .padding(.horizontal)
                    
                    
                    InfoCardView(
                        title: "Vehicle Assigned",
                        primaryText: vehicleName,
                        info: [
                            ("Type", trip.vehicleType.rawValue),
                            ("Distance", trip.distance),
                            ("Estimated Time", trip.eta),
                            ("Start Date", formattedDate(trip.startDate)),
                            ("End Date", formattedDate(trip.endDate))
                        ]
                    )
                    .padding(.horizontal)
                    
                    
                    InfoCardView(
                        title: "Driver Assigned",
                        primaryText: driverName,
                        info: [
                            ("Total Trips", "20"),
                            ("Distance Travelled", trip.distance)
                        ]
                    )
                    .padding(.horizontal)
                    
                    
                    Spacer(minLength: 40)
                }
                .padding(.top)
            }
        }
        .navigationTitle("Trip Details")
        .navigationBarTitleDisplayMode(.inline)
        
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Edit") {
                    showEditSheet = true
                }
            }
        }
        
        .sheet(isPresented: $showEditSheet) {
            AddEditTripView(tripViewModel: TripViewModel(), trip: trip)
                .onDisappear {
                    needsRefresh = true
                }
        }
        
        .onChange(of: needsRefresh) {
            if needsRefresh {
                refreshData()
                needsRefresh = false
            }
        }
        
        .onAppear {
            refreshData()
        }
    }
    
    
    private func refreshData() {
        
        vehicleViewModel.fetchVehicles()
        driverViewModel.fetchDrivers()
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            
            if let vehicle = vehicleViewModel.vehicles.first(where: { $0.id.uuidString == trip.vehicleID }) {
                vehicleName = vehicle.vehicleName
            } else {
                vehicleName = "Unknown Vehicle"
            }
            
            if let driver = driverViewModel.drivers.first(where: { $0.id.uuidString == trip.driver }) {
                driverName = driver.name
            } else {
                driverName = "Unknown Driver"
            }
        }
    }
    
    
    private func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }
    
    
    private func formattedTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "hh:mm a"
        return formatter.string(from: date)
    }
}


struct GlassCardView<Content: View>: View {
    
    @ViewBuilder let content: Content
    
    var body: some View {
        content
            .padding(16)
            .background(.ultraThinMaterial,
                        in: RoundedRectangle(cornerRadius: 22))
            .overlay(
                RoundedRectangle(cornerRadius: 22)
                    .stroke(Color.white.opacity(0.08), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.15), radius: 8, x: 0, y: 3)
    }
}

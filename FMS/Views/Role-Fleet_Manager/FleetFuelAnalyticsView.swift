import SwiftUI

struct FleetFuelAnalyticsView: View {
    @Environment(\.colorScheme) private var colorScheme
    @State private var fuelLogs: [FuelLog] = []
    
    private var totalDistance: Double {
        fuelLogs.map { $0.distanceKm }.reduce(0, +)
    }
    private var totalExpectedFuel: Double {
        fuelLogs.map { $0.expectedFuelL }.reduce(0, +)
    }
    private var totalActualFuel: Double {
        fuelLogs.map { $0.fuelUsedL }.reduce(0, +)
    }
    private var totalCost: Double {
        fuelLogs.map { $0.costINR }.reduce(0, +)
    }
    private var isEfficient: Bool {
        totalActualFuel <= totalExpectedFuel
    }
    
    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Fleet Analytics")
                            .font(.largeTitle)
                            .bold()
                        Text("Fuel tracking and optimization")
                            .foregroundColor(.gray)
                    }
                    Spacer()
                }
                .padding(.horizontal)
                
                // Summary Cards
                HStack(spacing: 16) {
                    summaryBox(title: "Total Distance", value: "\(Int(totalDistance)) km", icon: "road.lanes", color: AppColors.accent)
                    summaryBox(title: "Total Cost", value: "₹\(Int(totalCost))", icon: "indianrupeesign.circle", color: AppColors.accent)
                }
                .padding(.horizontal)
                
                // Efficiency Section
                VStack(spacing: 12) {
                    HStack {
                        Text("Fleet Efficiency")
                            .font(.headline)
                        Spacer()
                        Text(isEfficient ? "Optimal" : "Overusing")
                            .font(.subheadline.bold())
                            .foregroundColor(isEfficient ? .green : .red)
                    }
                    
                    HStack {
                        VStack(alignment: .leading) {
                            Text("Actual Fuel")
                                .font(.caption)
                                .foregroundColor(.gray)
                            Text("\(totalActualFuel, specifier: "%.1f") L")
                                .font(.title3.bold())
                        }
                        Spacer()
                        VStack(alignment: .trailing) {
                            Text("Estimated")
                                .font(.caption)
                                .foregroundColor(.gray)
                            Text("\(totalExpectedFuel, specifier: "%.1f") L")
                                .font(.title3.bold())
                        }
                    }
                    
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Rectangle()
                                .fill(Color.gray.opacity(0.2))
                                .frame(height: 12)
                            
                            Rectangle()
                                .fill(isEfficient ? Color.green : Color.red)
                                .frame(
                                    width: totalExpectedFuel == 0 ? 0 : geo.size.width * CGFloat(totalActualFuel / max(totalExpectedFuel, 1)),
                                    height: 12
                                )
                        }
                        .cornerRadius(6)
                    }
                    .frame(height: 12)
                }
                .padding()
                .background(Color(.systemBackground))
                .cornerRadius(16)
                .shadow(color: .black.opacity(0.05), radius: 5)
                .padding(.horizontal)
                
                // Recent Logs
                Text("Recent Fuel Logs")
                    .font(.title3.bold())
                    .padding(.horizontal)
                    .padding(.top, 8)
                
                if fuelLogs.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "pump.slash")
                            .font(.largeTitle)
                            .foregroundColor(AppColors.accent)
                        Text("No fuel data yet")
                            .foregroundColor(.gray)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 20)
                } else {
                    LazyVStack(spacing: 12) {
                        ForEach(fuelLogs) { log in
                            FleetFuelLogCard(log: log)
                        }
                    }
                    .padding(.horizontal)
                }
                
                Spacer(minLength: 80)
            }
            .padding(.top)
        }
        .background(AppColors.screenBackground(for: colorScheme).ignoresSafeArea())
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .onAppear {
            FirestoreService.shared.fetchFuelLogs { logs in
                self.fuelLogs = logs
            }
        }
    }
    
    private func summaryBox(title: String, value: String, icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
                .padding(10)
                .background(color.opacity(0.15))
                .clipShape(Circle())
            
            Text(value)
                .font(.title2.bold())
            
            Text(title)
                .font(.subheadline)
                .foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 5)
    }
}

struct FleetFuelLogCard: View {
    let log: FuelLog
    private var difference: Double { log.fuelUsedL - log.expectedFuelL }
    private var isEfficient: Bool { difference <= 0 }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(log.vehicleID)
                    .font(.headline)
                Spacer()
                Text(log.timestamp, style: .date)
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            
            HStack {
                VStack(alignment: .leading) {
                    Text("Distance")
                        .font(.caption)
                        .foregroundColor(.gray)
                    Text("\(Int(log.distanceKm)) KM")
                        .font(.subheadline.bold())
                }
                Spacer()
                VStack(alignment: .leading) {
                    Text("Cost")
                        .font(.caption)
                        .foregroundColor(.gray)
                    Text("₹\(Int(log.costINR))")
                        .font(.subheadline.bold())
                }
                Spacer()
                VStack(alignment: .trailing) {
                    Text(isEfficient ? "Efficient" : "Overused")
                        .font(.caption.bold())
                        .foregroundColor(isEfficient ? .green : .red)
                    Text(String(format: "%.1f L", log.fuelUsedL))
                        .font(.subheadline.bold())
                        .foregroundColor(isEfficient ? .green : .red)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 4)
    }
}

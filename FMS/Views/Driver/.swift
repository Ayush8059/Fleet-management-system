import SwiftUI
import FirebaseAuth

// MARK: - MAIN VIEW
struct DriverFuelLogView: View {
    @State private var fuelLogs: [FuelLog] = []

    var body: some View {
        NavigationView {
            VStack {
                // HEADER
                VStack(alignment: .leading, spacing: 4) {
                    Text("Fuel Optimization")
                        .font(.largeTitle)
                        .bold()

                    Text("Track efficiency across trips")
                        .foregroundColor(.gray)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()

                // LIST
                if fuelLogs.isEmpty {
                    VStack(spacing: 12) {
                        Spacer()
                        Image(systemName: "fuelpump.slash")
                            .font(.system(size: 40))
                            .foregroundColor(.secondary)
                        Text("No fuel logs yet")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        Text("Fuel data will appear here after completing trips.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                        Spacer()
                    }
                    .padding()
                } else {
                    ScrollView {
                        VStack(spacing: 16) {
                            ForEach(fuelLogs) { log in
                                FuelLogCard(log: log)
                            }
                        }
                        .padding(.horizontal)
                    }
                }
            }
            .onAppear {
                guard let uid = Auth.auth().currentUser?.uid else { return }
                FirestoreService.shared.fetchFuelLogs(forDriver: uid) { logs in
                    self.fuelLogs = logs
                }
            }
        }
    }
}

// MARK: - FUEL LOG CARD
struct FuelLogCard: View {
    let log: FuelLog

    private var difference: Double { log.fuelUsedL - log.expectedFuelL }
    private var isEfficient: Bool { difference <= 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // HEADER
            HStack {
                VStack(alignment: .leading) {
                    Text(log.tripID)
                        .font(.headline)
                    Text(log.vehicleID)
                        .foregroundColor(.gray)
                }

                Spacer()

                Text(isEfficient ? "Efficient" : "Overused")
                    .font(.caption)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background((isEfficient ? Color.green : Color.red).opacity(0.2))
                    .foregroundColor(isEfficient ? .green : .red)
                    .cornerRadius(12)
            }

            // DETAILS
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Distance: \(Int(log.distanceKm)) KM")
                    Text("Fuel Used: \(log.fuelUsedL, specifier: "%.1f") L")
                    Text("Expected: \(log.expectedFuelL, specifier: "%.1f") L")
                }

                Spacer()

                Text("₹\(Int(log.costINR))")
                    .font(.headline)
            }

            // FUEL BAR
            FuelBar(actual: log.fuelUsedL, expected: log.expectedFuelL)

            // INSIGHT
            if difference > 0 {
                Text("⚠️ +\(difference, specifier: "%.1f")L more than expected")
                    .font(.caption)
                    .foregroundColor(.red)
            } else {
                Text("✅ Saved \(abs(difference), specifier: "%.1f")L fuel")
                    .font(.caption)
                    .foregroundColor(.green)
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke((isEfficient ? Color.green : Color.red).opacity(0.4), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.05), radius: 5)
    }
}

// MARK: - FUEL BAR
struct FuelBar: View {
    let actual: Double
    let expected: Double

    var body: some View {
        VStack(alignment: .leading) {
            Text("Fuel Usage")
                .font(.caption)
                .foregroundColor(.gray)

            ZStack(alignment: .leading) {
                Rectangle()
                    .fill(Color.gray.opacity(0.2))
                    .frame(height: 8)

                GeometryReader { geo in
                    Rectangle()
                        .fill(actual > expected ? Color.red : Color.green)
                        .frame(
                            width: geo.size.width * CGFloat(actual / max(expected, 1)),
                            height: 8
                        )
                }
            }
            .frame(height: 8)
            .cornerRadius(4)
        }
    }
}

#Preview {
    DriverFuelLogView()
}

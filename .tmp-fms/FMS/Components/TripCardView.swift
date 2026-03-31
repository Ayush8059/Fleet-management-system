import SwiftUI
import Firebase
private let fleetAccent = Color(red: 0.10, green: 0.65, blue: 0.85)

struct TripCardView: View {

    let trip: Trip
    @State private var driverName: String = "Unknown Driver"

    var body: some View {

        VStack(alignment: .leading, spacing: 14) {

            // DRIVER HEADER

            HStack(spacing: 12) {

                Image(systemName: "person.circle.fill")
                    .font(.system(size: 38))
                    .foregroundStyle(fleetAccent)

                VStack(alignment: .leading, spacing: 2) {

                    Text(driverName)
                        .font(.headline)

                    Text(trip.vehicleType.rawValue)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()
            }


            // START + ETA CARD

            HStack {

                VStack(alignment: .leading, spacing: 6) {

                    Text("Start Location")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Text(trip.startLocation)
                        .font(.headline)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 6) {

                    Text("ETA")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Text(trip.eta)
                        .font(.headline)
                        .foregroundStyle(fleetAccent)
                }
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(.systemGray6))
            )
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 22)
                .fill(.ultraThinMaterial)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22)
                .stroke(fleetAccent.opacity(0.25), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.12), radius: 8, x: 0, y: 3)

        .onAppear {
            fetchDriverName()
        }
    }


    private func fetchDriverName() {
        let db = Firestore.firestore()
        let tripRef = db.collection("trips").document(trip.id.uuidString)

        tripRef.getDocument { document, error in
            if let error = error {
                print("❌ Error fetching trip details: \(error.localizedDescription)")
            } else if let document = document, document.exists,
                      let driver = document.get("driverName") as? String {
                DispatchQueue.main.async {
                    driverName = driver
                }
            }
        }
    }
}

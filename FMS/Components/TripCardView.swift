import SwiftUI
import Firebase
import CoreLocation

private let fleetAccent = Color(red: 0.10, green: 0.65, blue: 0.85)

struct TripCardView: View {

    @Environment(\.colorScheme) private var colorScheme
    let trip: Trip
    @State private var driverName: String = "Unknown Driver"
    @State private var shortStart: String = "—"
    @State private var shortEnd: String = "—"

    var body: some View {

        VStack(alignment: .leading, spacing: 14) {

            // DRIVER HEADER

            HStack(spacing: 12) {

                Image(systemName: "person.circle.fill")
                    .font(.system(size: 38))
                    .foregroundStyle(fleetAccent)
                    .frame(width: 40, height: 40, alignment: .center)

                VStack(alignment: .leading, spacing: 4) {

                    Text(driverName)
                        .font(.system(size: 16, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Text(trip.vehicleType.rawValue)
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }

                Spacer()
                
                StatusBadgeView(status: trip.status)
            }


            // START + ETA CARD

            HStack {

                VStack(alignment: .leading, spacing: 6) {

                    Text("Route")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    // show short start → short end; allow scaling to fit
                    Text("\(shortStart) → \(shortEnd)")
                        .font(.system(size: 14))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .layoutPriority(1)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 6) {

                    Text("ETA")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Text(formattedETA(from: trip.eta))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(fleetAccent)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
                .frame(minWidth: 72, alignment: .trailing)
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
                .fill(AppColors.cardBackground(for: colorScheme))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22)
                .stroke(AppColors.cardBorder(for: colorScheme), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.12), radius: 8, x: 0, y: 3)

        .onAppear {
            fetchDriverName()
            resolveShortStart()
            resolveShortEnd()
        }
    }

    private func resolveShortStart() {
        LocationHelpers.shortLocation(from: trip.startLocation) { short in
            DispatchQueue.main.async {
                shortStart = short
            }
        }
    }

    private func resolveShortEnd() {
        LocationHelpers.shortLocation(from: trip.endLocation) { short in
            DispatchQueue.main.async {
                shortEnd = short
            }
        }
    }

    private func fetchDriverName() {
        if trip.driver.isEmpty { return }
        
        let db = Firestore.firestore()
        db.collection("users").document(trip.driver).getDocument { document, error in
            if error != nil {
                // print("❌ Error fetching driver name: \(error.localizedDescription)")
            } else if let document = document, document.exists,
                      let fetchedName = document.get("name") as? String {
                DispatchQueue.main.async {
                    self.driverName = fetchedName.isEmpty ? "Unknown" : fetchedName
                }
            }
        }
    }
}

// MARK: - ETA Formatter (compact)
private func formattedETA(from etaString: String) -> String {
    // extract integer minutes from strings like "125 min" or "125"
    let digits = etaString.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()
    guard let minutes = Int(digits), minutes >= 0 else { return etaString.isEmpty ? "—" : etaString }
    if minutes < 60 { return "\(minutes) min" }
    let hours = minutes / 60
    let remMin = minutes % 60
    if hours < 24 {
        return remMin == 0 ? "\(hours)h" : "\(hours)h\(remMin)m"
    }
    let days = hours / 24
    let remHours = hours % 24
    return remHours == 0 ? "\(days)d" : "\(days)d\(remHours)h"
}

// MARK: - Location helper with cache + fallback
private class LocationHelpers {
    private static let cache = NSCache<NSString, NSString>()

    static func shortLocation(from address: String, completion: @escaping (String) -> Void) {
        let trimmed = address.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { completion("—"); return }

        if let cached = cache.object(forKey: trimmed as NSString) {
            completion(cached as String); return
        }

        let geocoder = CLGeocoder()
        geocoder.geocodeAddressString(trimmed) { placemarks, _ in
            if let p = placemarks?.first {
                if let locality = p.locality, !locality.isEmpty {
                    cache.setObject(locality as NSString, forKey: trimmed as NSString)
                    completion(locality); return
                }
                if let sub = p.subLocality, !sub.isEmpty {
                    cache.setObject(sub as NSString, forKey: trimmed as NSString)
                    completion(sub); return
                }
                if let admin = p.administrativeArea, !admin.isEmpty {
                    cache.setObject(admin as NSString, forKey: trimmed as NSString)
                    completion(admin); return
                }
            }
            // Fallback: take last non-empty CSV token
            let tokens = trimmed.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
            let short = tokens.last.map { String($0) } ?? trimmed
            cache.setObject(short as NSString, forKey: trimmed as NSString)
            completion(short)
        }
    }
}

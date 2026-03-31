import SwiftUI
import MapKit
import FirebaseFirestore

struct TripDetailsView: View {
    
    let trip: Trip
    
    @StateObject private var vehicleViewModel = VehicleViewModel()
    @StateObject private var driverViewModel = DriverViewModel()
    
    @State private var vehicleName: String = "Loading..."
    @State private var driverName: String = "Loading..."
    @State private var dynamicDriverTrips: Int = 0
    
    @State private var showCancelAlert = false
    @State private var showDeleteAlert = false
    @State private var isCancelled = false
    @State private var showEditSheet = false
    @State private var needsRefresh = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {

        ZStack {

            AppColors.screenBackground(for: colorScheme)
                .ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 20) {

                    // Map Card
                    GlassCardView {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(alignment: .top) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Live Route")
                                        .font(.caption)
                                        .foregroundColor(.secondary)

                                    HStack(spacing: 6) {
                                        Text(shortRoute(trip.startLocation, trip.endLocation))
                                            .font(.headline)
                                            .bold()

                                        Spacer()

                                        if trip.status.lowercased() == "live" || trip.status.lowercased() == "ongoing" {
                                            Text("LIVE")
                                                .font(.caption2.bold())
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 4)
                                                .background(Color.red.opacity(0.12), in: Capsule())
                                                .foregroundColor(.red)
                                        }
                                    }
                                }
                            }

                            RouteMapView(
                                startAddress: trip.startLocation, 
                                endAddress: trip.endLocation, 
                                currentLat: trip.currentLat, 
                                currentLng: trip.currentLng
                            )
                                .frame(height: 220)
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16)
                                        .stroke(Color.white.opacity(0.06), lineWidth: 1)
                                )
                        }
                    }
                    .padding(.horizontal, 16)

                    // Trip Info Card
                    GlassCardView {
                        VStack(spacing: 12) {
                            HStack {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Route")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Text(shortRoute(trip.startLocation, trip.endLocation))
                                        .font(.body.bold())
                                }

                                Spacer()

                                VStack(alignment: .trailing, spacing: 6) {
                                    Text("Departure")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Text(formattedDate(trip.startDate))
                                        .font(.body.bold())
                                }
                            }

                            Divider()

                            HStack {
                                VStack(alignment: .leading) {
                                    Text("ETA")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Text(formatETA(trip.eta))
                                        .font(.body.bold())
                                }

                                Spacer()

                                VStack(alignment: .trailing) {
                                    Text("Distance")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Text(trip.distance)
                                        .font(.body.bold())
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16)

                    // Assigned Vehicle Card
                    GlassCardView {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("Vehicle Assigned")
                                    .font(.headline)
                                Spacer()
                                Text(vehicleName)
                                    .font(.subheadline).bold()
                            }

                            HStack(spacing: 16) {
                                VStack(alignment: .leading) {
                                    Text("Type")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Text(trip.vehicleType.rawValue)
                                        .font(.body.bold())
                                }

                                VStack(alignment: .leading) {
                                    Text("Start")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Text(formattedTime(trip.startDate))
                                        .font(.body.bold())
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16)

                    // Driver Card
                    GlassCardView {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("Driver Assigned")
                                    .font(.headline)
                                Spacer()
                                Text(driverName)
                                    .font(.subheadline.bold())
                            }

                            HStack {
                                Text("Total Trips")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Spacer()
                                Text("\(dynamicDriverTrips)")
                                    .font(.body.bold())
                            }
                        }
                    }
                    .padding(.horizontal, 16)

                    let isLocked = trip.status.lowercased() == "started" || 
                                   trip.status.lowercased() == "completed" || 
                                   trip.status.lowercased() == "in progress"
                                   
                    // Cancel Trip Button
                    if !isCancelled && !isLocked && trip.status.lowercased() != "cancelled" {
                        Button(role: .destructive) {
                            showCancelAlert = true
                        } label: {
                            HStack {
                                Image(systemName: "xmark.circle.fill")
                                Text("Cancel Trip")
                            }
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.red, in: RoundedRectangle(cornerRadius: 14))
                        }
                        .padding(.horizontal, 16)
                    }

                    if trip.status == "pending_manager_approval" && !isCancelled {
                        Button {
                            approveTripExecution()
                        } label: {
                            HStack {
                                Image(systemName: "checkmark.seal.fill")
                                Text("Approve for Execution")
                            }
                            .font(.headline.bold())
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.green, in: RoundedRectangle(cornerRadius: 14))
                        }
                        .padding(.horizontal, 16)
                    }

                    if !isLocked {
                        Button(role: .destructive) {
                            showDeleteAlert = true
                        } label: {
                            HStack {
                                Image(systemName: "trash.fill")
                                Text("Delete Trip")
                            }
                            .font(.subheadline.bold())
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 14))
                        }
                        .padding(.horizontal, 16)
                    }

                    if isCancelled {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(AppColors.accent)
                            Text("Trip has been cancelled")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, 16)
                    }

                    Spacer(minLength: 40)
                }
                .padding(.top)
            }
        }
        .navigationTitle("Trip Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack(spacing: 16) {
                    ShareLink(item: generateTripSummary()) {
                        Image(systemName: "square.and.arrow.up")
                    }
                    let isCurrentlyLocked = trip.status.lowercased() == "started" || 
                                            trip.status.lowercased() == "completed" || 
                                            trip.status.lowercased() == "in progress"
                                            
                    if !isCurrentlyLocked {
                        Button("Edit") {
                            showEditSheet = true
                        }
                    }
                }
            }
        }
        .toolbar(.visible, for: .navigationBar)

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
        
        .alert("Cancel Trip?", isPresented: $showCancelAlert) {
            Button("Yes, Cancel", role: .destructive) {
                cancelTrip()
            }
            Button("No", role: .cancel) { }
        } message: {
            Text("This action will cancel the trip and free the assigned driver. This cannot be undone.")
        }
        .alert("Delete Trip?", isPresented: $showDeleteAlert) {
            Button("Delete", role: .destructive) {
                deleteTrip()
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("This will remove the trip record permanently.")
        }
        
        .onAppear {
            refreshData()
        }
    }
    private func approveTripExecution() {
        let db = Firestore.firestore()
        db.collection("trips").document(trip.id.uuidString).updateData(["status": "ready_for_start"]) { error in
            if error == nil {
                // print("✅ Trip approved for execution")
                
                // Notify the driver
                if !trip.driver.isEmpty {
                    NotificationViewModel.sendNotification(
                        type: .newTripAssigned,
                        title: "Trip Approved",
                        message: "The pre-trip inspection for trip \(trip.id.uuidString.prefix(6)) was approved. You may now start the trip.",
                        recipientRole: "driver",
                        recipientID: trip.driver,
                        relatedID: trip.id.uuidString
                    )
                }
                
                DispatchQueue.main.async { 
                    self.needsRefresh = true 
                }
            }
        }
    }
    
    private func cancelTrip() {
        let db = Firestore.firestore()
        db.collection("trips").document(trip.id.uuidString).updateData(["status": "Cancelled"]) { error in
            if error == nil {
                DispatchQueue.main.async { self.isCancelled = true }
                // Free the driver
                if !trip.driver.isEmpty {
                    db.collection("drivers").document(trip.driver).updateData(["driverStatus": "available"])
                }
            }
        }
    }

    private func deleteTrip() {
        FirestoreService.shared.deleteTrip(tripID: trip.id.uuidString) { success, _ in
            if success {
                DispatchQueue.main.async {
                    dismiss()
                }
            }
        }
    }
    
    
    private func refreshData() {
        
        let db = Firestore.firestore()
        
        // Fetch Vehicle
        if !trip.vehicleID.isEmpty {
            db.collection("vehicles").document(trip.vehicleID).getDocument { doc, _ in
                if let doc = doc, doc.exists, let name = doc.data()?["vehicleName"] as? String {
                    DispatchQueue.main.async { self.vehicleName = name }
                }
            }
        }
        
        // Fetch Driver — try drivers collection first, then users
        if !trip.driver.isEmpty {
            db.collection("drivers").document(trip.driver).getDocument { doc, _ in
                if let doc = doc, doc.exists, let name = doc.data()?["name"] as? String, !name.isEmpty {
                    DispatchQueue.main.async { self.driverName = name }
                } else {
                    // Fallback: check users collection
                    db.collection("users").document(trip.driver).getDocument { doc, _ in
                        if let doc = doc, doc.exists, let name = doc.data()?["name"] as? String {
                            DispatchQueue.main.async { self.driverName = name }
                        } else {
                            DispatchQueue.main.async { self.driverName = "Unknown Driver" }
                        }
                    }
                }
            }
        }
        
        // Fetch Driver completely accurate dynamic trips (Completed trips only)
        FirestoreService.shared.fetchDriverTrips(driverID: trip.driver) { driverTrips in
            let completedCount = driverTrips.filter { $0.status.lowercased() == "completed" }.count
            DispatchQueue.main.async {
                self.dynamicDriverTrips = completedCount
            }
        }
    }
    
    private func generateTripSummary() -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        
        return """
        FMS Trip Summary
        ----------------------
        Trip ID: \(trip.id.uuidString)
        Status: \(trip.status)
        
        Driver: \(driverName)
        Vehicle: \(vehicleName) (\(trip.vehicleType.rawValue))
        
        Route details:
        From: \(trip.startLocation)
        To: \(trip.endLocation)
        Distance: \(trip.distance)
        ETA: \(trip.eta)
        
        Schedule:
        Start Date: \(formatter.string(from: trip.startDate))
        End Date: \(formatter.string(from: trip.endDate))
        """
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

    private func shortRoute(_ start: String, _ end: String) -> String {
        // Simplify to City → City by splitting on commas or spaces
        let s = start.components(separatedBy: ",").first?.trimmingCharacters(in: .whitespacesAndNewlines) ?? start
        let e = end.components(separatedBy: ",").first?.trimmingCharacters(in: .whitespacesAndNewlines) ?? end
        return "\(s) → \(e)"
    }

    private func formatETA(_ etaString: String) -> String {
        // Filter digits for parsing (to handle "1916 min")
        let digits = etaString.filter { "0123456789".contains($0) }
        if let mins = Int(digits) {
            if mins < 60 {
                return "\(mins) min"
            } else if mins < 1440 {
                let hrs = mins / 60
                let rmin = mins % 60
                if rmin == 0 { return "\(hrs) hr" }
                return "\(hrs) hr \(rmin) min"
            } else {
                let days = mins / 1440
                let rem = mins % 1440
                let hrs = rem / 60
                if hrs == 0 { return "\(days) day" }
                return "\(days) day \(hrs) hr"
            }
        }
        // fallback: return original
        return etaString.isEmpty ? "—" : etaString
    }
}


struct GlassCardView<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme

    @ViewBuilder let content: Content
    
    var body: some View {
        content
            .padding(16)
            .background(AppColors.cardBackground(for: colorScheme),
                        in: RoundedRectangle(cornerRadius: 22))
            .overlay(
                RoundedRectangle(cornerRadius: 22)
                    .stroke(AppColors.cardBorder(for: colorScheme), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.15), radius: 8, x: 0, y: 3)
    }
}

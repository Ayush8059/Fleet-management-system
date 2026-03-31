import FirebaseFirestore
import FirebaseAuth
class DriverViewModel: ObservableObject {
    @Published var drivers: [Driver] = []
    @Published var driver: Driver?
//    @Published var trips: [Trip] = []
    private let db = Firestore.firestore()
    
    init() {
        fetchDrivers()
    }

    func addDriver(_ driver: Driver) {
        FirestoreService.shared.addDriver(driver) { error in
            if error != nil {
                // print("❌ Error adding driver: \(error.localizedDescription)")
            } else {
                self.fetchDrivers()
            }
        }
    }

    func fetchDrivers() {
        FirestoreService.shared.fetchDrivers { fetchedDrivers in
            DispatchQueue.main.async {
                self.drivers = fetchedDrivers
                // print("✅ Driver list updated from Firestore with \(fetchedDrivers.count) drivers.")
            }
        }
    }


    func deleteDriver(_ driver: Driver) {
        FirestoreService.shared.deleteDriver(driverID: driver.id) { success, error in
            if success {
                DispatchQueue.main.async {
                    self.drivers.removeAll { $0.id == driver.id }
                    
                }
            }
        }
    }

//    func loadDriver(driverID: String) {
//            FirestoreService.shared.fetchDriver(driverID: driverID) { [weak self] fetchedDriver in
//                DispatchQueue.main.async {
//                    self?.driver = fetchedDriver
//                }
//            }
//        }

//    func loadTrips(driverID: String) {
//        FirestoreService.shared.fetchUpcomingTripsForDriver(driverID: driverID) { trips in
//            DispatchQueue.main.async {
//                self.trips = trips
//                print("✅ Loaded \(trips.count) upcoming trips for driver \(driverID)")
//            }
//        }
//    }

    // 🔹 Update Driver Availability
    func updateAvailability(isAvailable: Bool) {
        guard let driverID = driver?.id else {
            // print("❌ Error: Driver ID is nil")
            return
        }

        print("🔄 Updating driver \(driverID) to \(isAvailable ? "Available" : "Unavailable")")

        FirestoreService.shared.updateDriverAvailability(driverID: driverID, isAvailable: isAvailable) { success, error in
            if success {
                DispatchQueue.main.async {
                    self.driver?.driverStatus = isAvailable ? .available : .unavailable
                }
                // print("✅ Driver availability updated in Firestore")
            } else if error != nil {
//                print("❌ Error updating availability: \(error.localizedDescription)")
            }
        }
    }

//    func acceptTrip(trip: Trip) {
//        FirestoreService.shared.addTrip(trip: trip) { success, error in
//            if success {
//                DispatchQueue.main.async {
//                    self.trips.append(trip)
//                }
//            }
//        }
//    }
    
//    func fetchTrips() {
//        FirestoreService.shared.fetchTrips { trips in
//            DispatchQueue.main.async {
//                self.trips = trips.map { trip in
//                    var modifiedTrip = trip
//                    if modifiedTrip.status.isEmpty { // ✅ Ensuring default status
//                        modifiedTrip.status = "Pending"
//                    }
//                    return modifiedTrip
//                }
//            }
//        }
//    }

//    func fetchTrips() {
//        FirestoreService.shared.fetchTrips { trips in
//            DispatchQueue.main.async {
//                self.trips = trips
//            }
//        }
//    }
////    
//    func updateTripStatus(tripID: String, newStatus: String) {
//            FirestoreService.shared.updateTripStatus(tripID: tripID, newStatus: newStatus) { success, error in
//                if success {
//                    DispatchQueue.main.async {
//                        if let index = self.trips.firstIndex(where: { $0.id.uuidString == tripID }) {
//                            self.trips[index].status = newStatus
//                        }
//                    }
//                }
//            }
//        }
//    
    
    
//    func loadCurrentDriver() {
//            guard let userID = Auth.auth().currentUser?.uid else {
//                print("❌ No user is logged in")
//                return
//            }
//            
//            print("✅ Fetching Driver for User ID: \(userID)") // ✅ DEBUG
//
//            FirestoreService.shared.fetchDriver(driverID: userID) { [weak self] fetchedDriver in
//                DispatchQueue.main.async {
//                    if let driver = fetchedDriver {
//                        print("✅ Driver Fetched: \(driver.name)") // ✅ DEBUG
//                    } else {
//                        print("❌ Driver Not Found in Firestore")
//                    }
//                    self?.driver = fetchedDriver
//                }
//            }
//        }
    func loadCurrentDriver() {
        guard let currentUser = Auth.auth().currentUser,
              let userEmail = currentUser.email else {
            // print("❌ No user is logged in or email unavailable")
            return
        }
        
        // print("✅ Looking up driver for email: \(userEmail)")
        
        // Query drivers collection by email (since doc ID ≠ auth UID)
        let db = Firestore.firestore()
        db.collection("drivers")
            .whereField("email", isEqualTo: userEmail)
            .getDocuments { [weak self] snapshot, error in
                if error != nil {
                    // print("❌ Error fetching driver by email: \(error.localizedDescription)")
                    return
                }
                
                guard let doc = snapshot?.documents.first else {
                    // print("❌ No Driver Found for email: \(userEmail)")
                    // Fallback: try direct document lookup by auth UID
                    self?.fetchDriverFromFirestore(driverID: currentUser.uid)
                    return
                }
                
                let data = doc.data()
                let driver = self?.parseDriverData(data)
                
                DispatchQueue.main.async {
                    if driver != nil {
                        // print("✅ Driver Found: \(driver.name)")
                    }
                    self?.driver = driver
                }
            }
    }

    func fetchDriverFromFirestore(driverID: String) {
        FirestoreService.shared.fetchDriver(driverID: driverID) { [weak self] fetchedDriver in
            DispatchQueue.main.async {
                if fetchedDriver != nil {
                    // print("✅ Driver Found (fallback): \(driver.name)")
                } else {
                    // print("❌ No Driver Found in Firestore")
                }
                self?.driver = fetchedDriver
            }
        }
    }
    
    /// Parse driver data dictionary into Driver model
    private func parseDriverData(_ data: [String: Any]) -> Driver? {
        let ageValue: String
        if let ageString = data["age"] as? String {
            ageValue = ageString
        } else if let ageInt = data["age"] as? Int {
            ageValue = String(ageInt)
        } else {
            ageValue = ""
        }
        
        let driverStatus: DriverStatus
        if let statusString = data["driverStatus"] as? String,
           let status = DriverStatus(rawValue: statusString) {
            driverStatus = status
        } else {
            driverStatus = .available
        }
        
        let vehicleTypes = (data["vehicleType"] as? [String])?.compactMap {
            VehicleType(rawValue: $0)
        } ?? []
        
        let traveledDistance = data["distanceTraveled"] as? String
            ?? data["istanceTraveled"] as? String
            ?? "0 km"
        
        return Driver(
            id: data["id"] as? String ?? "",
            name: data["name"] as? String ?? "Unknown",
            age: ageValue,
            address: data["address"] as? String ?? "",
            mobileNumber: data["mobileNumber"] as? String ?? "",
            driverStatus: driverStatus,
            email: data["email"] as? String ?? "",
            licenseID: data["licenseID"] as? String ?? "",
            vehicleType: vehicleTypes,
            totalTrips: data["totalTrips"] as? Int ?? 0,
            experienceInYears: data["experienceInYears"] as? Int ?? 0,
            istanceTraveled: traveledDistance
        )
    }
    func fetchFilteredDrivers(vehicleType: String, completion: @escaping ([Driver]) -> Void) {
        
        FirestoreService.shared.fetchDrivers { drivers in
            
            let filtered = drivers.filter { driver in
                driver.vehicleType.contains(where: { $0.rawValue == vehicleType }) &&
                driver.driverStatus == .available
            }
            
            completion(filtered)
        }
    }
    func updateTripStatus(tripID: String, newStatus: String) {
        let db = Firestore.firestore()
        let tripRef = db.collection("trips").document(tripID)

        tripRef.updateData(["status": newStatus]) { error in
            if error != nil {
                // print("❌ Firestore Update Error: \(error.localizedDescription)")
            } else {
                // print("✅ Trip status updated to \(newStatus) in Firestore")
            }
        }
    }

    
}

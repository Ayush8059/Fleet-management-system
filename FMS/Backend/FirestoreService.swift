//
//  FirestoreService.swift
//  FMS
//

import Foundation
import FirebaseFirestore
import FirebaseAuth
import CoreLocation

class FirestoreService {
    static let shared = FirestoreService()
    private let db = Firestore.firestore()
    
    private init() {}
    
    func addDriver(_ driver: Driver, completion: @escaping (Error?) -> Void) {
        let driverData: [String: Any] = [
            "id": driver.id,
            "userId": driver.id,
            "name": driver.name,
            "age": Int(driver.age) ?? 0,
            "address": driver.address,
            "mobileNumber": driver.mobileNumber,
            "email": driver.email,
            "licenseID": driver.licenseID,
            "vehicleType": driver.vehicleType.map { $0.rawValue },
            "experienceInYears": driver.experienceInYears,
            "totalTrips": driver.totalTrips,
            "distanceTraveled": driver.istanceTraveled,
            "driverStatus": driver.driverStatus.rawValue,
            "role": "driver",
            "createdAt": Timestamp()
        ]
        
        db.collection("drivers").document(driver.id).setData(driverData, merge: true) { error in
            if error != nil {
                // print("❌ Error adding driver: \(error.localizedDescription)")
            } else {
                // print("✅ Driver added successfully!")
            }
            completion(error)
        }
    }
    
    func fetchDrivers(completion: @escaping ([Driver]) -> Void) {
        db.collection("drivers").getDocuments { snapshot, error in
            guard let documents = snapshot?.documents, error == nil else {
                // print("❌ Error fetching drivers: \(error?.localizedDescription ?? "Unknown error")")
                completion([])
                return
            }
            
            let drivers = documents.compactMap { doc -> Driver? in
                let data = doc.data()
                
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
                
                let ageValue: String
                if let ageString = data["age"] as? String {
                    ageValue = ageString
                } else if let ageInt = data["age"] as? Int {
                    ageValue = String(ageInt)
                } else {
                    ageValue = ""
                }
                
                let traveledDistance = data["distanceTraveled"] as? String
                ?? data["istanceTraveled"] as? String
                ?? "0 km"
                
                return Driver(
                    id: data["id"] as? String ?? "",
                    name: data["name"] as? String ?? "",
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
            
            completion(drivers)
        }
    }
    
    func fetchDriver(driverID: String, completion: @escaping (Driver?) -> Void) {
        db.collection("drivers").document(driverID).getDocument { snapshot, error in
            if error != nil {
                // print("❌ Firestore Error: \(error.localizedDescription)")
                completion(nil)
                return
            }
            
            guard let data = snapshot?.data() else {
                // print("❌ Driver not found for ID: \(driverID)")
                completion(nil)
                return
            }
            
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
            
            let driver = Driver(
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
            
            completion(driver)
        }
    }
    
    func deleteDriver(driverID: String, completion: @escaping (Bool, String?) -> Void) {
        db.collection("drivers").document(driverID).updateData(["isDeleted": true]) { error in
            if let error = error {
                // print("❌ Firestore Soft Delete Error: \(error.localizedDescription)")
                completion(false, "Firestore Soft Delete Error: \(error.localizedDescription)")
            } else {
                // print("✅ Driver soft-deleted from Firestore")
                completion(true, nil)
            }
        }
    }
    
    func updateDriverAvailability(driverID: String, isAvailable: Bool, completion: @escaping (Bool, String?) -> Void) {
        let status = isAvailable ? "available" : "unavailable"
        let driverRef = db.collection("drivers").document(driverID)
        
        driverRef.getDocument { document, error in
            if let error = error {
                // print("❌ Error checking driver document: \(error.localizedDescription)")
                completion(false, error.localizedDescription)
                return
            }
            
            guard let document = document, document.exists else {
                // print("❌ Error: No driver found with ID \(driverID). Cannot update availability.")
                completion(false, "No driver found.")
                return
            }
            
            driverRef.updateData(["driverStatus": status]) { error in
                if let error = error {
                    // print("❌ Firestore Update Error: \(error.localizedDescription)")
                    completion(false, error.localizedDescription)
                } else {
                    // print("✅ Driver availability updated to \(status) in Firestore")
                    completion(true, nil)
                }
            }
        }
    }
    
    func saveVehicle(vehicle: Vehicle, completion: @escaping (Bool, String?) -> Void) {
        let vehicleData: [String: Any] = [
            "id": vehicle.id.uuidString,
            "vehicleName": vehicle.vehicleName,
            "year": vehicle.year,
            "vehicleType": vehicle.vehicleType.rawValue,
            "totalTrips": vehicle.totalTrips,
            "status": vehicle.status.rawValue,
            "vin": vehicle.vin,
            "rcExpiryDate": vehicle.rcExpiryDate.timeIntervalSince1970,
            "pollutionExpiryDate": vehicle.pollutionExpiryDate.timeIntervalSince1970,
            "insuranceExpiryDate": vehicle.insuranceExpiryDate.timeIntervalSince1970,
            "permitExpiryDate": vehicle.permitExpiryDate.timeIntervalSince1970,
            "chassisNumber": vehicle.chassisNumber,
            "engineNumber": vehicle.engineNumber,
            "lastMaintenanceKm": vehicle.lastMaintenanceKm
        ]
        
        db.collection("vehicles").document(vehicle.id.uuidString).setData(vehicleData, merge: true) { error in
            if let error = error {
                // print("❌ Firestore Save Error: \(error.localizedDescription)")
                completion(false, "Firestore Save Error: \(error.localizedDescription)")
            } else {
                // print("✅ Vehicle successfully saved to Firestore")
                completion(true, nil)
            }
        }
    }
    
    func fetchVehicles(completion: @escaping ([Vehicle]) -> Void) {
        db.collection("vehicles").getDocuments { snapshot, error in
            guard let documents = snapshot?.documents, error == nil else {
                // print("❌ Error fetching vehicles: \(error?.localizedDescription ?? "Unknown error")")
                completion([])
                return
            }
            
            let vehicles = documents.compactMap { doc -> Vehicle? in
                let data = doc.data()
                
                let statusString = data["status"] as? String ?? "available"
                let vehicleStatus = VehicleStatus(rawValue: statusString) ?? .available
                
                let totalTripsValue: String
                if let totalTripsString = data["totalTrips"] as? String {
                    totalTripsValue = totalTripsString
                } else if let totalTripsInt = data["totalTrips"] as? Int {
                    totalTripsValue = String(totalTripsInt)
                } else {
                    totalTripsValue = "0"
                }
                
                return Vehicle(
                    id: UUID(uuidString: data["id"] as? String ?? "") ?? UUID(),
                    vehicleName: data["vehicleName"] as? String ?? "",
                    year: data["year"] as? Int ?? 0,
                    vehicleType: VehicleType(rawValue: data["vehicleType"] as? String ?? "car") ?? .car,
                    totalTrips: totalTripsValue,
                    status: vehicleStatus,
                    vin: data["vin"] as? String ?? "",
                    rcExpiryDate: Date(timeIntervalSince1970: data["rcExpiryDate"] as? TimeInterval ?? 0),
                    pollutionExpiryDate: Date(timeIntervalSince1970: data["pollutionExpiryDate"] as? TimeInterval ?? 0),
                    insuranceExpiryDate: Date(timeIntervalSince1970: data["insuranceExpiryDate"] as? TimeInterval ?? 0),
                    permitExpiryDate: Date(timeIntervalSince1970: data["permitExpiryDate"] as? TimeInterval ?? 0),
                    chassisNumber: data["chassisNumber"] as? Int ?? 0,
                    engineNumber: data["engineNumber"] as? Int ?? 0,
                    lastMaintenanceKm: data["lastMaintenanceKm"] as? Int ?? 0
                )
            }
            
            completion(vehicles)
        }
    }
    
    func fetchAvailableVehicles(completion: @escaping ([Vehicle]) -> Void) {
        db.collection("vehicles").addSnapshotListener { snapshot, error in
            guard let documents = snapshot?.documents, error == nil else {
                // print("❌ Error fetching vehicles: \(error?.localizedDescription ?? "Unknown error")")
                completion([])
                return
            }
            
            let vehicles = documents.compactMap { doc -> Vehicle? in
                let data = doc.data()
                
                let statusString = data["status"] as? String ?? "available"
                let vehicleStatus = VehicleStatus(rawValue: statusString) ?? .available
                
                let totalTripsValue: String
                if let totalTripsString = data["totalTrips"] as? String {
                    totalTripsValue = totalTripsString
                } else if let totalTripsInt = data["totalTrips"] as? Int {
                    totalTripsValue = String(totalTripsInt)
                } else {
                    totalTripsValue = "0"
                }
                
                return Vehicle(
                    id: UUID(uuidString: data["id"] as? String ?? "") ?? UUID(),
                    vehicleName: data["vehicleName"] as? String ?? "",
                    year: data["year"] as? Int ?? 0,
                    vehicleType: VehicleType(rawValue: data["vehicleType"] as? String ?? "car") ?? .car,
                    totalTrips: totalTripsValue,
                    status: vehicleStatus,
                    vin: data["vin"] as? String ?? "",
                    rcExpiryDate: Date(timeIntervalSince1970: data["rcExpiryDate"] as? TimeInterval ?? 0),
                    pollutionExpiryDate: Date(timeIntervalSince1970: data["pollutionExpiryDate"] as? TimeInterval ?? 0),
                    insuranceExpiryDate: Date(timeIntervalSince1970: data["insuranceExpiryDate"] as? TimeInterval ?? 0),
                    permitExpiryDate: Date(timeIntervalSince1970: data["permitExpiryDate"] as? TimeInterval ?? 0),
                    chassisNumber: data["chassisNumber"] as? Int ?? 0,
                    engineNumber: data["engineNumber"] as? Int ?? 0,
                    lastMaintenanceKm: data["lastMaintenanceKm"] as? Int ?? 0
                )
            }
            
            DispatchQueue.main.async {
                completion(vehicles)
            }
        }
    }
    
    func deleteVehicle(vehicleID: String, completion: @escaping (Bool, String?) -> Void) {
        db.collection("vehicles").document(vehicleID).updateData(["isDeleted": true]) { error in
            if let error = error {
                // print("❌ Firestore Soft Delete Error: \(error.localizedDescription)")
                completion(false, "Firestore Soft Delete Error: \(error.localizedDescription)")
            } else {
                // print("✅ Vehicle soft-deleted from Firestore")
                completion(true, nil)
            }
        }
    }
    
    func saveTrip(trip: Trip, completion: @escaping (Bool, String?) -> Void) {
        let managerEmail = "princebaghal637@gmail.com"
        let tripData: [String: Any] = [
            "id": trip.id.uuidString,
            "startLocation": trip.startLocation,
            "endLocation": trip.endLocation,
            "vehicleType": trip.vehicleType.rawValue,
            "vehicleID": trip.vehicleID,
            "eta": trip.eta,
            "distance": trip.distance,
            "startDate": trip.startDate.timeIntervalSince1970,
            "endDate": trip.endDate.timeIntervalSince1970,
            "driver": trip.driver,
            "managerEmail": managerEmail,
            "status": trip.status
        ]
        
        db.collection("trips").document(trip.id.uuidString).setData(tripData, merge: true) { error in
            if let error = error {
                // print("❌ Firestore Save Error: \(error.localizedDescription)")
                completion(false, "Firestore Save Error: \(error.localizedDescription)")
            } else {
                // print("✅ Trip successfully saved to Firestore")
                completion(true, nil)
            }
        }
    }
    
    func addTrip(trip: Trip, completion: @escaping (Bool, String?) -> Void) {
        
        getAutoAssignedDriver(vehicleType: trip.vehicleType.rawValue) { driver in
            
            guard let driver = driver else {
                completion(false, "No driver available")
                return
            }
            
            let tripData: [String: Any] = [
                "id": trip.id.uuidString,
                "startLocation": trip.startLocation,
                "endLocation": trip.endLocation,
                "vehicleType": trip.vehicleType.rawValue,
                "vehicleID": trip.vehicleID,
                "eta": trip.eta,
                "distance": trip.distance,
                "startDate": trip.startDate.timeIntervalSince1970,
                "endDate": trip.endDate.timeIntervalSince1970,
                "driver": driver.id,
                "status": "Pending"
            ]
            
            // ✅ SAVE TRIP
            self.db.collection("trips")
                .document(trip.id.uuidString)
                .setData(tripData) { error in
                    
                    if let error = error {
                        completion(false, error.localizedDescription)
                    } else {
                        
                        // ✅ UPDATE DRIVER (VERY IMPORTANT)
                        self.db.collection("drivers")
                            .document(driver.id)
                            .updateData([
                                "totalTrips": driver.totalTrips + 1,
                                "lastAssignedAt": Timestamp(),
                                "driverStatus": "unavailable" // 🔥 FIX
                            ])
                        
                        completion(true, nil)
                    }
                }
        }
    }
    func fetchTrips(completion: @escaping ([Trip]) -> Void) {
        db.collection("trips").addSnapshotListener { snapshot, error in
            guard let documents = snapshot?.documents, error == nil else {
                // print("❌ Error fetching trips: \(error?.localizedDescription ?? "Unknown error")")
                completion([])
                return
            }
            
            let trips = documents.compactMap { doc -> Trip? in
                let data = doc.data()
                
                return Trip(
                    id: UUID(uuidString: data["id"] as? String ?? "") ?? UUID(),
                    startLocation: data["startLocation"] as? String ?? "",
                    endLocation: data["endLocation"] as? String ?? "",
                    vehicleType: VehicleType(rawValue: data["vehicleType"] as? String ?? "car") ?? .car,
                    vehicleID: data["vehicleID"] as? String ?? "",
                    eta: data["eta"] as? String ?? "",
                    distance: data["distance"] as? String ?? "",
                    startDate: Date(timeIntervalSince1970: data["startDate"] as? TimeInterval ?? 0),
                    endDate: Date(timeIntervalSince1970: data["endDate"] as? TimeInterval ?? 0),
                    driver: data["driver"] as? String ?? "",
                    status: data["status"] as? String ?? "Pending"
                )
            }
            
            DispatchQueue.main.async {
                completion(trips)
            }
        }
    }
    
    func fetchCompletedTrips(completion: @escaping ([Trip]) -> Void) {
        db.collection("trips")
            .whereField("status", isEqualTo: "Completed")
            .getDocuments { snapshot, error in
                guard let documents = snapshot?.documents, error == nil else {
                    // print("❌ Error fetching completed trips: \(error?.localizedDescription ?? "Unknown error")")
                    completion([])
                    return
                }
                
                let trips = documents.compactMap { doc -> Trip? in
                    let data = doc.data()
                    
                    return Trip(
                        id: UUID(uuidString: data["id"] as? String ?? "") ?? UUID(),
                        startLocation: data["startLocation"] as? String ?? "",
                        endLocation: data["endLocation"] as? String ?? "",
                        vehicleType: VehicleType(rawValue: data["vehicleType"] as? String ?? "car") ?? .car,
                        vehicleID: data["vehicleID"] as? String ?? "",
                        eta: data["eta"] as? String ?? "",
                        distance: data["distance"] as? String ?? "",
                        startDate: Date(timeIntervalSince1970: data["startDate"] as? TimeInterval ?? 0),
                        endDate: Date(timeIntervalSince1970: data["endDate"] as? TimeInterval ?? 0),
                        driver: data["driver"] as? String ?? "",
                        status: data["status"] as? String ?? "Pending"
                    )
                }
                
                completion(trips)
            }
    }
    
    func deleteTrip(tripID: String, completion: @escaping (Bool, String?) -> Void) {
        db.collection("trips").document(tripID).delete { error in
            if let error = error {
                // print("❌ Firestore Delete Error: \(error.localizedDescription)")
                completion(false, "Firestore Delete Error: \(error.localizedDescription)")
            } else {
                // print("✅ Trip successfully deleted from Firestore")
                completion(true, nil)
            }
        }
    }
    
    func fetchDriverTrips(driverID: String, completion: @escaping ([Trip]) -> Void) {
        
        db.collection("trips")
            .whereField("driver", isEqualTo: driverID) // ✅ FIX
            .addSnapshotListener { snapshot, error in
                
                guard let documents = snapshot?.documents, error == nil else {
                    // print("❌ Error fetching driver trips: \(error?.localizedDescription ?? "Unknown error")")
                    completion([])
                    return
                }
                
                let trips = documents.compactMap { doc -> Trip? in
                    let data = doc.data()
                    
                    return Trip(
                        id: UUID(uuidString: data["id"] as? String ?? "") ?? UUID(),
                        startLocation: data["startLocation"] as? String ?? "",
                        endLocation: data["endLocation"] as? String ?? "",
                        vehicleType: VehicleType(rawValue: data["vehicleType"] as? String ?? "car") ?? .car,
                        vehicleID: data["vehicleID"] as? String ?? "",
                        eta: data["eta"] as? String ?? "",
                        distance: data["distance"] as? String ?? "",
                        startDate: Date(timeIntervalSince1970: data["startDate"] as? TimeInterval ?? 0),
                        endDate: Date(timeIntervalSince1970: data["endDate"] as? TimeInterval ?? 0),
                        driver: data["driver"] as? String ?? "",
                        status: data["status"] as? String ?? "Pending"
                    )
                }
                
                DispatchQueue.main.async {
                    completion(trips)
                }
            }
    }
    func getAutoAssignedDriver(
        vehicleType: String,
        completion: @escaping (Driver?) -> Void
    ) {
        db.collection("drivers")
            .whereField("vehicleType", arrayContains: vehicleType)
            .whereField("driverStatus", isEqualTo: "available") // ✅ FIX
            .getDocuments { snapshot, error in
                
                if error != nil {
                    // print("❌ Error:", error.localizedDescription)
                    completion(nil)
                    return
                }
                
                guard let documents = snapshot?.documents else {
                    completion(nil)
                    return
                }
                
                let drivers = documents.compactMap { doc -> (driver: Driver, lastAssigned: Date)? in
                    let data = doc.data()
                    if data["isDeleted"] as? Bool == true { return nil }
                    
                    let timestamp = data["lastAssignedAt"] as? Timestamp
                    let lastDate = timestamp?.dateValue() ?? Date.distantPast
                    
                    let driver = Driver(
                        id: data["id"] as? String ?? "",
                        name: data["name"] as? String ?? "",
                        age: data["age"] as? String ?? "",
                        address: data["address"] as? String ?? "",
                        mobileNumber: data["mobileNumber"] as? String ?? "",
                        driverStatus: .available,
                        email: data["email"] as? String ?? "",
                        licenseID: data["licenseID"] as? String ?? "",
                        vehicleType: [],
                        totalTrips: data["totalTrips"] as? Int ?? 0,
                        experienceInYears: data["experienceInYears"] as? Int ?? 0,
                        istanceTraveled: data["distanceTraveled"] as? String ?? "0 km"
                    )
                    
                    return (driver, lastDate)
                }
                
                let sorted = drivers.sorted {
                    $0.lastAssigned < $1.lastAssigned
                }
                
                completion(sorted.first?.driver)
            }
    }
    
    // 🚚 Trip Assign Email (Driver)
    func sendTripAssignEmail(to email: String, start: String, end: String) {
        
        let serviceID = "service_ccyxwwo"
        let templateID = "template_vcs8q31"
        let publicKey = "mAGI9Tgi2zkiZ2C5p"
        let privateKey = "L-e3GcJ8MJ6NUwuMV9xQw"
        
        _ = URL(string: "https://api.emailjs.com/api/v1.0/email/send")!
        
        let parameters: [String: Any] = [
            "service_id": serviceID,
            "template_id": templateID,
            "user_id": publicKey,
            "accessToken": privateKey,
            "template_params": [
                "to_email": email,
                "start": start,
                "end": end
            ]
        ]
        
        sendEmailRequest(parameters)
    }
    
    
    // ✅ Manager Email (Trip Accepted)
    func sendManagerEmail(to email: String, start: String, end: String, driverName: String) {
        
        let serviceID = "service_p7wq3h5"
        let templateID = "template_124ii5e"
        let publicKey = "Q98pg2vuVKxkE86MC"
        let privateKey = "HWf7C5cNfnWruT2xppjfH"
        
        let parameters: [String: Any] = [
            "service_id": serviceID,
            "template_id": templateID,
            "user_id": publicKey,
            "accessToken": privateKey,
            "template_params": [
                "to_email": email,
                "start": start,
                "end": end,
                "driver_name": driverName
            ]
        ]
        
        sendEmailRequest(parameters)
    }
    
    // 🔥 Common API Call
    private func sendEmailRequest(_ parameters: [String: Any]) {
        
        let url = URL(string: "https://api.emailjs.com/api/v1.0/email/send")!
        
        guard let jsonData = try? JSONSerialization.data(withJSONObject: parameters) else {
            // print("❌ JSON Encoding Failed")
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = jsonData
        
        URLSession.shared.dataTask(with: request) { _, response, error in
            
            if error != nil {
                // print("❌ Email Error:", error.localizedDescription)
                return
            }
            
            if response != nil {
                // print("📡 Email Status:", httpResponse.statusCode)
            }
            
        }.resume()
    }
    
    //    func fetchDriverTrips(driverName: String, completion: @escaping ([Trip]) -> Void) {
    //        db.collection("trips").whereField("driver", isEqualTo: driverName).getDocuments { snapshot, error in
    //            guard let documents = snapshot?.documents, error == nil else {
    //                print("❌ Error fetching driver trips: \(error?.localizedDescription ?? "Unknown error")")
    //                completion([])
    //                return
    //            }
    //
    //            let trips = documents.compactMap { doc -> Trip? in
    //                let data = doc.data()
    //
    //                return Trip(
    //                    id: UUID(uuidString: data["id"] as? String ?? "") ?? UUID(),
    //                    startLocation: data["startLocation"] as? String ?? "",
    //                    endLocation: data["endLocation"] as? String ?? "",
    //                    vehicleType: VehicleType(rawValue: data["vehicleType"] as? String ?? "car") ?? .car,
    //                    vehicleID: data["vehicleID"] as? String ?? "",
    //                    eta: data["eta"] as? String ?? "",
    //                    distance: data["distance"] as? String ?? "",
    //                    startDate: Date(timeIntervalSince1970: data["startDate"] as? TimeInterval ?? 0),
    //                    endDate: Date(timeIntervalSince1970: data["endDate"] as? TimeInterval ?? 0),
    //                    driver: data["driver"] as? String ?? "",
    //                    status: data["status"] as? String ?? "Pending"
    //                )
    //            }
    //
    //            completion(trips)
    //        }
    //    }
    
    func fetchUpcomingTripsForDriver(driverID: String, completion: @escaping ([Trip]) -> Void) {
        db.collection("trips")
            .whereField("driver", isEqualTo: driverID)
            .order(by: "startDate", descending: false)
            .getDocuments { snapshot, error in
                guard let documents = snapshot?.documents, error == nil else {
                    // print("❌ Firestore Fetch Trips Error: \(error?.localizedDescription ?? "Unknown error")")
                    completion([])
                    return
                }
                
                let trips = documents.compactMap { doc -> Trip? in
                    let data = doc.data()
                    
                    return Trip(
                        id: UUID(uuidString: data["id"] as? String ?? "") ?? UUID(),
                        startLocation: data["startLocation"] as? String ?? "",
                        endLocation: data["endLocation"] as? String ?? "",
                        vehicleType: VehicleType(rawValue: data["vehicleType"] as? String ?? "car") ?? .car,
                        vehicleID: data["vehicleID"] as? String ?? "",
                        eta: data["eta"] as? String ?? "",
                        distance: data["distance"] as? String ?? "",
                        startDate: Date(timeIntervalSince1970: data["startDate"] as? TimeInterval ?? 0),
                        endDate: Date(timeIntervalSince1970: data["endDate"] as? TimeInterval ?? 0),
                        driver: data["driver"] as? String ?? "",
                        status: data["status"] as? String ?? "Pending"
                    )
                }
                
                // print("✅ Found \(trips.count) upcoming trips for driver \(driverID)")
                completion(trips)
            }
    }
    
    func updateTripStatus(tripID: String, newStatus: String, completion: @escaping (Bool, Error?) -> Void) {
        
        db.collection("trips").document(tripID).getDocument { snapshot, error in
            
            guard let data = snapshot?.data() else {
                // print("❌ No data found")
                return
            }
            
            let managerEmail = "mukulparashar0512@gmail.com"
            let start = data["startLocation"] as? String ?? ""
            let driverID = data["driver"] as? String ?? ""
            let end = data["endLocation"] as? String ?? ""
            
            self.db.collection("trips").document(tripID).updateData(["status": newStatus]) { error in
                
                if let error = error {
                    completion(false, error)
                } else {
                    completion(true, nil)
                    
                    // ✅ EMAIL WHEN ACCEPTED
                    if newStatus.lowercased() == "accepted" {
                        self.db.collection("drivers").document(driverID).getDocument { snapshot, _ in
                            let driverName = snapshot?.data()?["name"] as? String ?? "Driver"
                            
                            self.sendManagerEmail(
                                to: managerEmail,
                                start: start,
                                end: end,
                                driverName: driverName
                            )
                        }
                    }
                    
                    // 🔥🔥 IMPORTANT FIX (YOU ASKED)
                    if newStatus.lowercased() == "started" {
                        self.db.collection("drivers")
                            .document(driverID)
                            .updateData([
                                "driverStatus": "on_trip"
                            ])
                    }
                    
                    if newStatus.lowercased() == "completed" {
                        self.db.collection("drivers")
                            .document(driverID)
                            .updateData([
                                "driverStatus": "available",
                                "completedTrips": FieldValue.increment(Int64(1))
                            ])
                    }
                }
            }
        }
    }
    func addInventoryItem(_ item: InventoryItem, completion: @escaping (Bool, Error?) -> Void) {
        
        let itemData: [String: Any] = [
            "id": item.id,
            "name": item.name,
            "quantity": item.quantity,
            "price": item.price,
            "status": item.status
        ]
        
        db.collection("inventory").document(item.id).setData(itemData, merge: true) { error in
            if let error = error {
                // print("❌ Error adding inventory item: \(error.localizedDescription)")
                completion(false, error)
            } else {
                // print("✅ Inventory item added successfully")
                completion(true, nil)
            }
        }
    }
    func fetchInventoryItems(completion: @escaping ([InventoryItem]) -> Void) {
        db.collection("inventory").addSnapshotListener { snapshot, error in
            guard let documents = snapshot?.documents, error == nil else {
                // print("❌ Error fetching inventory: \(error?.localizedDescription ?? "Unknown error")")
                completion([])
                return
            }
            
            let items = documents.compactMap { doc -> InventoryItem? in
                let data = doc.data()
                return InventoryItem(
                    id: data["id"] as? String ?? doc.documentID,
                    name: data["name"] as? String ?? "",
                    quantity: data["quantity"] as? Int ?? 0,
                    price: data["price"] as? Double ?? 0.0,
                    status: data["status"] as? String ?? "Available"
                )
            }
            
            DispatchQueue.main.async {
                completion(items)
            }
        }
    }
    
    func updateInventoryItem(id: String, newQuantity: Int, completion: @escaping (Bool, Error?) -> Void) {
        let itemRef = db.collection("inventory").document(id)
        
        itemRef.updateData(["quantity": newQuantity]) { error in
            if let error = error {
                // print("❌ Firestore update error: \(error.localizedDescription)")
                completion(false, error)
            } else {
                completion(true, nil)
            }
        }
    }
    
    func deleteInventoryItem(itemID: String, completion: @escaping (Bool, Error?) -> Void) {
        db.collection("inventory").document(itemID).delete { error in
            if let error = error {
                completion(false, error)
            } else {
                completion(true, nil)
            }
        }
    }
    
    func checkIfMaintenanceRequestExists(vehicleID: String, completion: @escaping (Bool, String?) -> Void) {
        db.collection("maintenanceRequests")
            .whereField("vehicleID", isEqualTo: vehicleID)
            .getDocuments { snapshot, error in
                if error != nil {
                    // print("❌ Error fetching maintenance requests: \(error.localizedDescription)")
                    completion(false, nil)
                    return
                }
                
                if let documents = snapshot?.documents, !documents.isEmpty {
                    let status = documents.first?["status"] as? String ?? "Pending"
                    completion(true, status)
                } else {
                    completion(false, nil)
                }
            }
    }
    
    func submitMaintenanceRequest(_ request: MaintenanceRequestModel, completion: @escaping (Bool) -> Void) {
        checkIfMaintenanceRequestExists(vehicleID: request.vehicleID) { exists, _ in
            if exists {
                // print("⚠️ A request already exists for this vehicle!")
                completion(false)
                return
            }
            
            let requestData: [String: Any] = [
                "id": request.id,
                "vehicleID": request.vehicleID,
                "vehicleName": request.vehicleName,
                "dueDate": Timestamp(date: request.dueDate),
                "serviceType": request.serviceType,
                "status": request.status,
                "issueDescription": request.issueDescription,
                "maintenanceType": request.maintenanceType,
                "priority": request.priority,
                "reportedBy": request.reportedBy,
                "reportedById": request.reportedById,
                "reportedAt": Timestamp(date: request.reportedAt),
                "partsAvailabilityConfirmed": request.partsAvailabilityConfirmed,
                "causeIdentified": request.causeIdentified
            ]
            
            self.db.collection("maintenanceRequests").document(request.id).setData(requestData, merge: true) { error in
                if error != nil {
                    // print("❌ Firestore Write Error: \(error.localizedDescription)")
                    completion(false)
                } else {
                    // print("✅ Successfully saved maintenance request for \(request.vehicleID)")
                    completion(true)
                }
            }
        }
    }
    
    func fetchMaintenanceRequests(completion: @escaping ([MaintenanceRequestModel]) -> Void) {
        db.collection("maintenanceRequests").addSnapshotListener { snapshot, error in
            if error != nil {
                // print("❌ Error fetching maintenance requests: \(error.localizedDescription)")
                completion([])
                return
            }
            
            guard let documents = snapshot?.documents else {
                // print("❌ No maintenance request documents found.")
                completion([])
                return
            }
            
            var requests: [MaintenanceRequestModel] = []
            
            for document in documents {
                let data = document.data()
                let id = document.documentID
                let vehicleID = data["vehicleID"] as? String ?? "N/A"
                let vehicleName = data["vehicleName"] as? String ?? "Unknown"
                let dueDate = (data["dueDate"] as? Timestamp)?.dateValue() ?? Date()
                let serviceType = data["serviceType"] as? String ?? "Not Provided"
                let status = data["status"] as? String ?? "Pending"
                
                let request = MaintenanceRequestModel(
                    id: id,
                    vehicleID: vehicleID,
                    vehicleName: vehicleName,
                    dueDate: dueDate,
                    status: status,
                    serviceType: serviceType,
                    issueDescription: data["issueDescription"] as? String ?? "",
                    maintenanceType: data["maintenanceType"] as? String ?? "",
                    priority: data["priority"] as? String ?? "",
                    reportedBy: data["reportedBy"] as? String ?? "",
                    reportedById: data["reportedById"] as? String ?? "",
                    reportedAt: (data["reportedAt"] as? Timestamp)?.dateValue() ?? Date(),
                    partsAvailabilityConfirmed: data["partsAvailabilityConfirmed"] as? Bool ?? false,
                    causeIdentified: data["causeIdentified"] as? Bool ?? false,
                    imageData: nil
                )
                
                requests.append(request)
            }
            
            DispatchQueue.main.async {
                completion(requests)
            }
        }
    }
    
    
    
    func updateMaintenanceRequestStatus(requestID: String, newStatus: String, completion: @escaping (Bool) -> Void) {
        let requestRef = db.collection("maintenanceRequests").document(requestID)
        
        requestRef.updateData(["status": newStatus]) { error in
            if error != nil {
                // print("❌ Error updating maintenance request status: \(error.localizedDescription)")
                completion(false)
            } else {
                // print("✅ Maintenance request status updated to \(newStatus)")
                completion(true)
            }
        }
    }
    
    func deleteMaintenanceRequest(requestID: String, completion: @escaping (Bool) -> Void) {
        db.collection("maintenanceRequests").document(requestID).delete { error in
            if error != nil {
                // print("❌ Error deleting maintenance request: \(error.localizedDescription)")
                completion(false)
            } else {
                // print("✅ Maintenance request deleted")
                completion(true)
            }
        }
    }
    
    // MARK: - Odometer Readings
    
    func fetchLatestOdometerReading(vehicleID: String, completion: @escaping (OdometerReading?) -> Void) {
        db.collection("odometerReadings")
            .whereField("vehicleID", isEqualTo: vehicleID)
            .order(by: "timestamp", descending: true)
            .limit(to: 1)
            .getDocuments { snapshot, error in
                if error != nil {
                    // print("❌ Error fetching odometer reading: \(error.localizedDescription)")
                    completion(nil)
                    return
                }
                
                guard let doc = snapshot?.documents.first else {
                    completion(nil)
                    return
                }
                
                let data = doc.data()
                let reading = OdometerReading(
                    id: doc.documentID,
                    vehicleID: data["vehicleID"] as? String ?? "",
                    driverID: data["driverID"] as? String ?? "",
                    readingKm: data["readingKm"] as? Int ?? 0,
                    timestamp: (data["timestamp"] as? Timestamp)?.dateValue() ?? Date()
                )
                completion(reading)
            }
    }
    
    func fetchOdometerReadings(vehicleID: String, completion: @escaping ([OdometerReading]) -> Void) {
        db.collection("odometerReadings")
            .whereField("vehicleID", isEqualTo: vehicleID)
            .order(by: "timestamp", descending: true)
            .getDocuments { snapshot, error in
                guard let documents = snapshot?.documents, error == nil else {
                    // print("❌ Error fetching odometer readings: \(error?.localizedDescription ?? "Unknown error")")
                    completion([])
                    return
                }
                
                let readings = documents.compactMap { doc -> OdometerReading? in
                    let data = doc.data()
                    return OdometerReading(
                        id: doc.documentID,
                        vehicleID: data["vehicleID"] as? String ?? "",
                        driverID: data["driverID"] as? String ?? "",
                        readingKm: data["readingKm"] as? Int ?? 0,
                        timestamp: (data["timestamp"] as? Timestamp)?.dateValue() ?? Date()
                    )
                }
                completion(readings)
            }
    }
    
    func addOdometerReading(_ reading: OdometerReading, completion: @escaping (Bool, Error?) -> Void) {
        let readingData: [String: Any] = [
            "id": reading.id,
            "vehicleID": reading.vehicleID,
            "driverID": reading.driverID,
            "readingKm": reading.readingKm,
            "timestamp": Timestamp(date: reading.timestamp)
        ]
        
        db.collection("odometerReadings").document(reading.id).setData(readingData) { error in
            if let error = error {
                // print("❌ Error adding odometer reading: \(error.localizedDescription)")
                completion(false, error)
            } else {
                // print("✅ Odometer reading added: \(reading.readingKm) km")
                completion(true, nil)
            }
        }
    }
    
    // MARK: - Automatic Maintenance Scheduling
    
    /// Checks if a vehicle has exceeded the 5,000 km maintenance threshold
    /// and auto-creates a maintenance request if needed.
    func checkAndScheduleMaintenance(vehicleID: String, vehicleName: String, currentKm: Int, completion: @escaping (Bool) -> Void) {
        let maintenanceThresholdKm = 5000
        
        // Fetch the vehicle to get lastMaintenanceKm
        db.collection("vehicles").document(vehicleID).getDocument { [weak self] snapshot, error in
            guard let self = self, let data = snapshot?.data() else {
                // print("❌ Vehicle not found for maintenance check")
                completion(false)
                return
            }
            
            let lastMaintenanceKm = data["lastMaintenanceKm"] as? Int ?? 0
            let kmSinceLastMaintenance = currentKm - lastMaintenanceKm
            
            guard kmSinceLastMaintenance >= maintenanceThresholdKm else {
                print("ℹ️ Vehicle \(vehicleName): \(kmSinceLastMaintenance) km since last maintenance — no service needed yet")
                completion(false)
                return
            }
            
            // print("⚠️ Vehicle \(vehicleName): \(kmSinceLastMaintenance) km since last maintenance — scheduling service")
            
            // Check if a pending/in-progress request already exists
            self.checkIfMaintenanceRequestExists(vehicleID: vehicleID) { exists, status in
                if exists, let status = status, status != "Completed" {
                    print("ℹ️ Maintenance request already exists with status: \(status)")
                    completion(false)
                    return
                }
                
                // Auto-create maintenance request
                let request = MaintenanceRequestModel(
                    id: UUID().uuidString,
                    vehicleID: vehicleID,
                    vehicleName: vehicleName,
                    dueDate: Date().addingTimeInterval(7 * 24 * 60 * 60), // Due in 7 days
                    status: "Pending",
                    serviceType: "Scheduled (Odometer - \(currentKm) km)",
                    issueDescription: "Automatic scheduled maintenance",
                    maintenanceType: "Scheduled",
                    priority: "Medium",
                    reportedBy: "System",
                    reportedById: "system_auto",
                    reportedAt: Date(),
                    partsAvailabilityConfirmed: false,
                    causeIdentified: true,
                    imageData: nil
                )
                
                self.submitMaintenanceRequest(request) { success in
                    if success {
                        // Update vehicle status to inMaintenance
                        self.db.collection("vehicles").document(vehicleID).updateData([
                            "status": "in Maintenance"
                        ])
                        // print("✅ Auto-maintenance request created for \(vehicleName)")
                    }
                    completion(success)
                }
            }
        }
    }
    
    // MARK: - Work Orders
    // 1. ADD: Saving to maintenanceAssignments
    func addWorkOrder(_ order: WorkOrder, completion: @escaping (Bool) -> Void) {
        let data: [String: Any] = [
            "id": order.id,
            "vehicleID": order.vehicleID,
            "vehicleName": order.vehicleName,
            "issueSummary": order.issueSummary,
            "priority": order.priority.rawValue,
            "status": order.status.rawValue,
            "createdAt": order.createdAt,
            "assignedPersonnelID": Auth.auth().currentUser?.uid ?? "",
            "repairNotes": order.repairNotes ?? "",
            "completedAt": order.completedAt != nil ? Timestamp(date: order.completedAt!) : NSNull(),
            "beforePhotoUrl": order.beforePhotoUrl ?? "",
            "afterPhotoUrl": order.afterPhotoUrl ?? "",
            "causeIdentified": order.causeIdentified ?? false,
            "partsChecked": order.partsChecked ?? false
        ]
        
        db.collection("maintenanceAssignments").document(order.id).setData(data) { error in
            completion(error == nil)
        }
    }
    
    // 2. FETCH: Fixed collection name and variable mapping
    func fetchWorkOrders(vehicleID: String? = nil, completion: @escaping ([WorkOrder]) -> Void) {
        var query: Query = db.collection("maintenanceAssignments")
        
        if let vehicleID = vehicleID {
            query = query.whereField("vehicleID", isEqualTo: vehicleID)
        }
        
        query = query.order(by: "createdAt", descending: true)
        
        query.addSnapshotListener { snapshot, error in
            if error != nil {
                // print("❌ Fetch Error: \(error.localizedDescription)")
                completion([])
                return
            }
            
            // This is the line that needs the ?? [] at the end
            let orders = snapshot?.documents.compactMap { doc -> WorkOrder? in
                let data = doc.data()
                
                return WorkOrder(
                    id: doc.documentID,
                    vehicleID: data["vehicleID"] as? String ?? "",
                    vehicleName: data["vehicleName"] as? String ?? "",
                    issueSummary: data["issueSummary"] as? String ?? "",
                    priority: RequestPriority(rawValue: data["priority"] as? String ?? "Medium") ?? .medium,
                    status: WorkOrderStatus(rawValue: data["status"] as? String ?? "Active") ?? .active,
                    assignedPersonnelID: data["assignedPersonnelID"] as? String ?? "",
                    createdAt: (data["createdAt"] as? Timestamp)?.dateValue() ?? Date(),
                    repairNotes: data["repairNotes"] as? String,
                    completedAt: (data["completedAt"] as? Timestamp)?.dateValue(),
                    beforePhotoUrl: data["beforePhotoUrl"] as? String,
                    afterPhotoUrl: data["afterPhotoUrl"] as? String,
                    causeIdentified: data["causeIdentified"] as? Bool,
                    partsChecked: data["partsChecked"] as? Bool
                )
            } ?? [] // <--- ADD THIS DEFAULT VALUE TO UNWRAP THE OPTIONAL

            DispatchQueue.main.async {
                completion(orders)
            }
        }
    }
    
    // 3. FETCH: Inspections mapped by vehicleID
    func fetchInspections(vehicleID: String, completion: @escaping ([Inspection]) -> Void) {
        db.collection("inspections")
            .whereField("vehicleId", isEqualTo: vehicleID)
            .order(by: "createdAt", descending: true)
            .addSnapshotListener { snapshot, error in
                if error != nil {
                    // print("❌ Error fetching inspections: \(error.localizedDescription)")
                    completion([])
                    return
                }
                
                let inspections = snapshot?.documents.compactMap { doc -> Inspection? in
                    let data = doc.data()
                    
                    let checklistData = data["checklist"] as? [[String: Any]] ?? []
                    let checklist = checklistData.map {
                        ChecklistItem(item: $0["item"] as? String ?? "", status: $0["status"] as? String ?? "ok")
                    }
                    
                    let createdAt: Date
                    if let timestamp = data["createdAt"] as? Timestamp {
                        createdAt = timestamp.dateValue()
                    } else {
                        createdAt = Date()
                    }
                    
                    let completedAt = (data["completedAt"] as? Timestamp)?.dateValue()
                    
                    return Inspection(
                        id: doc.documentID,
                        tripId: data["tripId"] as? String ?? "",
                        vehicleId: data["vehicleId"] as? String ?? "",
                        vehicleName: data["vehicleName"] as? String,
                        driverName: data["driverName"] as? String,
                        type: data["type"] as? String ?? "pre",
                        assignedTo: data["assignedTo"] as? String ?? "",
                        status: data["status"] as? String ?? "pending",
                        checklist: checklist,
                        notes: data["notes"] as? String ?? "",
                        createdAt: createdAt,
                        completedAt: completedAt
                    )
                } ?? []
                
                DispatchQueue.main.async {
                    completion(inspections)
                }
            }
    }
    
    // 3. UPDATE: Ensuring this matches the fetch collection
    func updateWorkOrderStatus(orderID: String, newStatus: WorkOrderStatus, completion: @escaping (Bool) -> Void) {
        db.collection("maintenanceAssignments").document(orderID).updateData(["status": newStatus.rawValue]) { error in
            completion(error == nil)
        }
    }

    func completeWorkOrder(orderID: String, notes: String, causeIdentified: Bool, partsChecked: Bool, completion: @escaping (Bool) -> Void) {
        let updateData: [String: Any] = [
            "status": WorkOrderStatus.completed.rawValue,
            "repairNotes": notes,
            "causeIdentified": causeIdentified,
            "partsChecked": partsChecked,
            "completedAt": Timestamp(date: Date())
        ]
        
        db.collection("maintenanceAssignments").document(orderID).updateData(updateData) { error in
            completion(error == nil)
        }
    }
    
    
    // MARK: - Live Map Tracking
    func updateTripLocation(tripID: String, lat: Double, lng: Double) {
        db.collection("trips").document(tripID).updateData([
            "currentLat": lat,
            "currentLng": lng
        ]) { error in
            if error != nil {
                // print("❌ Failed to update live location: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - Scheduled Services
    func addScheduledService(_ service: ScheduledService, completion: @escaping (Bool) -> Void) {
        let data: [String: Any] = [
            "id": service.id,
            "vehicleID": service.vehicleID,
            "serviceType": service.serviceType,
            "scheduledDate": service.scheduledDate,
            "status": service.status.rawValue,
            "createdAt": service.createdAt
        ]
        db.collection("scheduledServices").document(service.id).setData(data) { error in
            completion(error == nil)
        }
    }
    
    func fetchScheduledServices(completion: @escaping ([ScheduledService]) -> Void) {
        db.collection("scheduledServices").order(by: "scheduledDate", descending: false).addSnapshotListener { snapshot, error in
            guard let documents = snapshot?.documents, error == nil else {
                completion([])
                return
            }
            let services: [ScheduledService] = documents.compactMap { doc in
                let data = doc.data()
                guard let statusRaw = data["status"] as? String,
                      let status = ScheduledStatus(rawValue: statusRaw) else { return nil }
                
                return ScheduledService(
                    id: doc.documentID,
                    vehicleID: data["vehicleID"] as? String ?? "",
                    serviceType: data["serviceType"] as? String ?? "",
                    scheduledDate: (data["scheduledDate"] as? Timestamp)?.dateValue() ?? Date(),
                    status: status,
                    createdAt: (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
                )
            }
            DispatchQueue.main.async {
                completion(services)
            }
        }
    }
    
    func updateScheduledServiceStatus(serviceID: String, newStatus: ScheduledStatus, completion: @escaping (Bool) -> Void) {
        db.collection("scheduledServices").document(serviceID).updateData(["status": newStatus.rawValue]) { error in
            completion(error == nil)
        }
    }

    // MARK: - Real-time Listeners
    func listenToPendingMaintenanceRequests(completion: @escaping ([SystemMaintenanceRequest]) -> Void) {
        db.collection("maintenanceRequests")
            .whereField("status", isEqualTo: "Pending")
            .addSnapshotListener { snapshot, error in
                if error != nil {
                    // print("❌ Firestore Error: \(error.localizedDescription)")
                    completion([])
                    return
                }
                
                guard let documents = snapshot?.documents else {
                    // print("⚠️ No documents found with status 'Pending'")
                    completion([])
                    return
                }
                
                let requests = documents.compactMap { doc -> SystemMaintenanceRequest? in
                    let data = doc.data()
                    let reportedDate = (data["reportedAt"] as? Timestamp)?.dateValue() ?? Date()
                    let priority = RequestPriority(rawValue: data["priority"] as? String ?? "Low") ?? .low
                    
                    return SystemMaintenanceRequest(
                        id: doc.documentID,
                        vehicleID: data["vehicleID"] as? String ?? "Unknown ID",
                        vehicleName: data["vehicleName"] as? String ?? "Unknown Vehicle",
                        driverName: data["reportedBy"] as? String ?? "Unknown Driver",
                        issueDescription: data["issueDescription"] as? String ?? "No Description",
                        priority: priority,
                        timeReported: reportedDate
                    )
                }
                
                DispatchQueue.main.async {
                    // print("✅ Successfully fetched \(requests.count) pending requests.")
                    completion(requests)
                }
            }
    }

    // MARK: - Fuel Logs (DEV-112)
    func addFuelLog(_ log: FuelLog, completion: @escaping (Bool) -> Void) {
        let data: [String: Any] = [
            "tripID": log.tripID,
            "vehicleID": log.vehicleID,
            "driverID": log.driverID,
            "distanceKm": log.distanceKm,
            "fuelUsedL": log.fuelUsedL,
            "expectedFuelL": log.expectedFuelL,
            "costINR": log.costINR,
            "timestamp": Timestamp(date: log.timestamp)
        ]
        db.collection("fuelLogs").addDocument(data: data) { error in
            completion(error == nil)
        }
    }
    
    func fetchFuelLogs(completion: @escaping ([FuelLog]) -> Void) {
        db.collection("fuelLogs").order(by: "timestamp", descending: true).addSnapshotListener { snapshot, error in
            guard let documents = snapshot?.documents, error == nil else {
                completion([])
                return
            }
            let logs = documents.compactMap { doc -> FuelLog? in
                let d = doc.data()
                return FuelLog(
                    id: doc.documentID,
                    tripID: d["tripID"] as? String ?? "",
                    vehicleID: d["vehicleID"] as? String ?? "",
                    driverID: d["driverID"] as? String ?? "",
                    distanceKm: d["distanceKm"] as? Double ?? 0,
                    fuelUsedL: d["fuelUsedL"] as? Double ?? 0,
                    expectedFuelL: d["expectedFuelL"] as? Double ?? 0,
                    costINR: d["costINR"] as? Double ?? 0,
                    timestamp: (d["timestamp"] as? Timestamp)?.dateValue() ?? Date()
                )
            }
            DispatchQueue.main.async { completion(logs) }
        }
    }
    
    func fetchFuelLogs(forDriver driverID: String, completion: @escaping ([FuelLog]) -> Void) {
        db.collection("fuelLogs")
            .whereField("driverID", isEqualTo: driverID)
            .order(by: "timestamp", descending: true)
            .addSnapshotListener { snapshot, error in
                guard let documents = snapshot?.documents, error == nil else {
                    completion([])
                    return
                }
                let logs = documents.compactMap { doc -> FuelLog? in
                    let d = doc.data()
                    return FuelLog(
                        id: doc.documentID,
                        tripID: d["tripID"] as? String ?? "",
                        vehicleID: d["vehicleID"] as? String ?? "",
                        driverID: d["driverID"] as? String ?? "",
                        distanceKm: d["distanceKm"] as? Double ?? 0,
                        fuelUsedL: d["fuelUsedL"] as? Double ?? 0,
                        expectedFuelL: d["expectedFuelL"] as? Double ?? 0,
                        costINR: d["costINR"] as? Double ?? 0,
                        timestamp: (d["timestamp"] as? Timestamp)?.dateValue() ?? Date()
                    )
                }
                DispatchQueue.main.async { completion(logs) }
            }
    }
    
    // MARK: - Route Metrics Persistence (DEV-116)
    func saveRouteMetrics(tripID: String, distanceKm: Double, fuelEstimateL: Double, durationMin: Double) {
        db.collection("trips").document(tripID).updateData([
            "selectedRouteFuelEstimateL": fuelEstimateL,
            "selectedRouteDurationMin": durationMin
        ]) { error in
            if error != nil {
                // print("❌ Failed to save route metrics: \(error.localizedDescription)")
            } else {
                // print("✅ Route metrics saved for trip \(tripID)")
            }
        }
    }

    /// Persist exact driver-selected route geometry as [{lat, lng}, ...] for manager-side replay.
    /// Firestore iOS SDK does not support nested arrays (e.g. [[Double]]).
    func saveSelectedRouteGeometry(tripID: String, coordinates: [CLLocationCoordinate2D]) {
        let path = coordinates.map { ["lat": $0.latitude, "lng": $0.longitude] }
        guard path.count > 1 else { return }

        db.collection("trips").document(tripID).updateData([
            "selectedRoutePath": path
        ]) { error in
            if error != nil {
                // print("❌ Failed to save route geometry: \(error.localizedDescription)")
            } else {
                // print("✅ Route geometry saved for trip \(tripID)")
            }
        }
    }
    
    // MARK: - Trip Scheduling Conflict Detection (DEV-125)
    func checkTripConflicts(vehicleID: String, driverID: String, startDate: Date, endDate: Date, excludeTripID: String? = nil, completion: @escaping ([String]) -> Void) {
        var conflicts: [String] = []
        let group = DispatchGroup()
        
        // Check vehicle conflicts
        group.enter()
        db.collection("trips")
            .whereField("vehicleID", isEqualTo: vehicleID)
            .getDocuments { snapshot, _ in
                if let docs = snapshot?.documents {
                    for doc in docs {
                        let data = doc.data()
                        if let eid = excludeTripID, doc.documentID == eid { continue }
                        let status = data["status"] as? String ?? ""
                        guard status != "Completed" && status != "Cancelled" else { continue }
                        if let sTs = data["startDate"] as? Timestamp, let eTs = data["endDate"] as? Timestamp {
                            let s = sTs.dateValue(); let e = eTs.dateValue()
                            if startDate < e && endDate > s {
                                conflicts.append("🚗 Vehicle is already assigned to a trip from \(s.formatted(date: .abbreviated, time: .shortened)) to \(e.formatted(date: .abbreviated, time: .shortened))")
                            }
                        }
                    }
                }
                group.leave()
            }
        
        // Check driver conflicts
        group.enter()
        db.collection("trips")
            .whereField("driver", isEqualTo: driverID)
            .getDocuments { snapshot, _ in
                if let docs = snapshot?.documents {
                    for doc in docs {
                        let data = doc.data()
                        if let eid = excludeTripID, doc.documentID == eid { continue }
                        let status = data["status"] as? String ?? ""
                        guard status != "Completed" && status != "Cancelled" else { continue }
                        if let sTs = data["startDate"] as? Timestamp, let eTs = data["endDate"] as? Timestamp {
                            let s = sTs.dateValue(); let e = eTs.dateValue()
                            if startDate < e && endDate > s {
                                conflicts.append("👤 Driver is already assigned to a trip from \(s.formatted(date: .abbreviated, time: .shortened)) to \(e.formatted(date: .abbreviated, time: .shortened))")
                            }
                        }
                    }
                }
                group.leave()
            }
        
        group.notify(queue: .main) {
            completion(conflicts)
        }
    }
    
    // MARK: - Real-time Active Trips Listener (DEV-120)
    func listenToActiveTrips(completion: @escaping ([Trip]) -> Void) {
        db.collection("trips")
            .whereField("status", in: ["Active", "Started", "In Progress", "Accepted"])
            .addSnapshotListener { snapshot, error in
                guard let documents = snapshot?.documents, error == nil else {
                    completion([])
                    return
                }
                let trips = documents.compactMap { doc -> Trip? in
                    let d = doc.data()
                    guard let vehicleID = d["vehicleID"] as? String,
                          let startLoc = d["startLocation"] as? String,
                          let endLoc = d["endLocation"] as? String,
                          let startTs = d["startDate"] as? Timestamp,
                          let endTs = d["endDate"] as? Timestamp,
                          let driver = d["driver"] as? String else { return nil }
                    
                    let vtRaw = d["vehicleType"] as? String ?? "Car"
                    let vt = VehicleType(rawValue: vtRaw) ?? .car
                    
                    var trip = Trip(
                        id: UUID(),
                        startLocation: startLoc,
                        endLocation: endLoc,
                        vehicleType: vt,
                        vehicleID: vehicleID,
                        eta: d["eta"] as? String ?? "",
                        distance: d["distance"] as? String ?? "",
                        startDate: startTs.dateValue(),
                        endDate: endTs.dateValue(),
                        driver: driver,
                        status: d["status"] as? String ?? "Active"
                    )
                    trip.currentLat = d["currentLat"] as? Double
                    trip.currentLng = d["currentLng"] as? Double
                    trip.selectedRoutePath = self.decodeSelectedRoutePath(from: d["selectedRoutePath"])
                    return trip
                }
                DispatchQueue.main.async { completion(trips) }
            }
    }

    /// Backward/forward compatible parser for selected route geometry.
    /// Supports legacy [[Double]] and current [{lat, lng}] formats.
    private func decodeSelectedRoutePath(from raw: Any?) -> [[Double]]? {
        if let legacy = raw as? [[Double]], !legacy.isEmpty {
            return legacy
        }
        if let objectPath = raw as? [[String: Any]] {
            let decoded = objectPath.compactMap { point -> [Double]? in
                guard let lat = point["lat"] as? Double,
                      let lng = point["lng"] as? Double else { return nil }
                return [lat, lng]
            }
            return decoded.isEmpty ? nil : decoded
        }
        return nil
    }

}

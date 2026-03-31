//
//  FirestoreService.swift
//  FMS
//
//  Created by Naman Sharma on 17/02/25.
//

import Foundation
import FirebaseFirestore

class FirestoreService {
    static let shared = FirestoreService()
    private let db = Firestore.firestore()
    
    private init() {}
    
    func addDriver(_ driver: Driver, completion: @escaping (Error?) -> Void) {
        let driverData: [String: Any] = [
            "id": driver.id.uuidString,
            "userId": driver.id.uuidString,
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
        
        db.collection("drivers").document(driver.id.uuidString).setData(driverData, merge: true) { error in
            if let error = error {
                print("❌ Error adding driver: \(error.localizedDescription)")
            } else {
                print("✅ Driver added successfully!")
            }
            completion(error)
        }
    }
    
    func fetchDrivers(completion: @escaping ([Driver]) -> Void) {
        db.collection("drivers").getDocuments { snapshot, error in
            guard let documents = snapshot?.documents, error == nil else {
                print("❌ Error fetching drivers: \(error?.localizedDescription ?? "Unknown error")")
                completion([])
                return
            }
            
            let drivers = documents.compactMap { doc -> Driver? in
                let data = doc.data()
                
                let driverStatus: Driver.DriverStatus
                if let statusString = data["driverStatus"] as? String,
                   let status = Driver.DriverStatus(rawValue: statusString) {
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
                    id: UUID(uuidString: data["id"] as? String ?? "") ?? UUID(),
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
            if let error = error {
                print("❌ Firestore Error: \(error.localizedDescription)")
                completion(nil)
                return
            }
            
            guard let data = snapshot?.data() else {
                print("❌ Driver not found for ID: \(driverID)")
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
            
            let driverStatus: Driver.DriverStatus
            if let statusString = data["driverStatus"] as? String,
               let status = Driver.DriverStatus(rawValue: statusString) {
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
                id: UUID(uuidString: data["id"] as? String ?? "") ?? UUID(),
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
        db.collection("drivers").document(driverID).delete { error in
            if let error = error {
                print("❌ Firestore Delete Error: \(error.localizedDescription)")
                completion(false, "Firestore Delete Error: \(error.localizedDescription)")
            } else {
                print("✅ Driver successfully deleted from Firestore")
                completion(true, nil)
            }
        }
    }
    
    func updateDriverAvailability(driverID: String, isAvailable: Bool, completion: @escaping (Bool, String?) -> Void) {
        let status = isAvailable ? "available" : "unavailable"
        let driverRef = db.collection("drivers").document(driverID)
        
        driverRef.getDocument { document, error in
            if let error = error {
                print("❌ Error checking driver document: \(error.localizedDescription)")
                completion(false, error.localizedDescription)
                return
            }
            
            guard let document = document, document.exists else {
                print("❌ Error: No driver found with ID \(driverID). Cannot update availability.")
                completion(false, "No driver found.")
                return
            }
            
            driverRef.updateData(["driverStatus": status]) { error in
                if let error = error {
                    print("❌ Firestore Update Error: \(error.localizedDescription)")
                    completion(false, error.localizedDescription)
                } else {
                    print("✅ Driver availability updated to \(status) in Firestore")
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
            "engineNumber": vehicle.engineNumber
        ]
        
        db.collection("vehicles").document(vehicle.id.uuidString).setData(vehicleData, merge: true) { error in
            if let error = error {
                print("❌ Firestore Save Error: \(error.localizedDescription)")
                completion(false, "Firestore Save Error: \(error.localizedDescription)")
            } else {
                print("✅ Vehicle successfully saved to Firestore")
                completion(true, nil)
            }
        }
    }
    
    func fetchVehicles(completion: @escaping ([Vehicle]) -> Void) {
        db.collection("vehicles").getDocuments { snapshot, error in
            guard let documents = snapshot?.documents, error == nil else {
                print("❌ Error fetching vehicles: \(error?.localizedDescription ?? "Unknown error")")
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
                    engineNumber: data["engineNumber"] as? Int ?? 0
                )
            }
            
            completion(vehicles)
        }
    }
    
    func fetchAvailableVehicles(completion: @escaping ([Vehicle]) -> Void) {
        db.collection("vehicles").addSnapshotListener { snapshot, error in
            guard let documents = snapshot?.documents, error == nil else {
                print("❌ Error fetching vehicles: \(error?.localizedDescription ?? "Unknown error")")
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
                    engineNumber: data["engineNumber"] as? Int ?? 0
                )
            }
            
            DispatchQueue.main.async {
                completion(vehicles)
            }
        }
    }
    
    func deleteVehicle(vehicleID: String, completion: @escaping (Bool, String?) -> Void) {
        db.collection("vehicles").document(vehicleID).delete { error in
            if let error = error {
                print("❌ Firestore Delete Error: \(error.localizedDescription)")
                completion(false, "Firestore Delete Error: \(error.localizedDescription)")
            } else {
                print("✅ Vehicle successfully deleted from Firestore")
                completion(true, nil)
            }
        }
    }
    
    func saveTrip(trip: Trip, completion: @escaping (Bool, String?) -> Void) {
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
            "status": trip.status
        ]
        
        db.collection("trips").document(trip.id.uuidString).setData(tripData, merge: true) { error in
            if let error = error {
                print("❌ Firestore Save Error: \(error.localizedDescription)")
                completion(false, "Firestore Save Error: \(error.localizedDescription)")
            } else {
                print("✅ Trip successfully saved to Firestore")
                completion(true, nil)
            }
        }
    }
    
    func addTrip(trip: Trip, completion: @escaping (Bool, String?) -> Void) {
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
            "status": trip.status
        ]
        
        db.collection("trips").document(trip.id.uuidString).setData(tripData) { error in
            if let error = error {
                print("❌ Failed to add trip: \(error.localizedDescription)")
                completion(false, error.localizedDescription)
            } else {
                print("✅ Trip successfully added to Firestore")
                completion(true, nil)
            }
        }
    }
    
    func fetchTrips(completion: @escaping ([Trip]) -> Void) {
        db.collection("trips").addSnapshotListener { snapshot, error in
            guard let documents = snapshot?.documents, error == nil else {
                print("❌ Error fetching trips: \(error?.localizedDescription ?? "Unknown error")")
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
                    print("❌ Error fetching completed trips: \(error?.localizedDescription ?? "Unknown error")")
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
                print("❌ Firestore Delete Error: \(error.localizedDescription)")
                completion(false, "Firestore Delete Error: \(error.localizedDescription)")
            } else {
                print("✅ Trip successfully deleted from Firestore")
                completion(true, nil)
            }
        }
    }
    
    func fetchDriverTrips(driverName: String, completion: @escaping ([Trip]) -> Void) {
        db.collection("trips").whereField("driver", isEqualTo: driverName).getDocuments { snapshot, error in
            guard let documents = snapshot?.documents, error == nil else {
                print("❌ Error fetching driver trips: \(error?.localizedDescription ?? "Unknown error")")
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
    
    func fetchUpcomingTripsForDriver(driverID: String, completion: @escaping ([Trip]) -> Void) {
        db.collection("trips")
            .whereField("driver", isEqualTo: driverID)
            .order(by: "startDate", descending: false)
            .getDocuments { snapshot, error in
                guard let documents = snapshot?.documents, error == nil else {
                    print("❌ Firestore Fetch Trips Error: \(error?.localizedDescription ?? "Unknown error")")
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
                
                print("✅ Found \(trips.count) upcoming trips for driver \(driverID)")
                completion(trips)
            }
    }
    
    func updateTripStatus(tripID: String, newStatus: String, completion: @escaping (Bool, Error?) -> Void) {
        db.collection("trips").document(tripID).updateData(["status": newStatus]) { error in
            if let error = error {
                print("❌ Error updating trip status: \(error.localizedDescription)")
                completion(false, error)
            } else {
                print("✅ Trip status updated to \(newStatus)")
                completion(true, nil)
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
                print("❌ Error adding inventory item: \(error.localizedDescription)")
                completion(false, error)
            } else {
                print("✅ Inventory item added successfully")
                completion(true, nil)
            }
        }
    }
    
    func fetchInventoryItems(completion: @escaping ([InventoryItem]) -> Void) {
        db.collection("inventory").addSnapshotListener { snapshot, error in
            guard let documents = snapshot?.documents, error == nil else {
                print("❌ Error fetching inventory: \(error?.localizedDescription ?? "Unknown error")")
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
                print("❌ Firestore update error: \(error.localizedDescription)")
                completion(false, error)
            } else {
                completion(true, nil)
            }
        }
    }
    
    func removeInventoryItem(_ item: InventoryItem, completion: @escaping (Bool, Error?) -> Void) {
        db.collection("inventory").document(item.id).delete { error in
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
                if let error = error {
                    print("❌ Error fetching maintenance requests: \(error.localizedDescription)")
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
                print("⚠️ A request already exists for this vehicle!")
                completion(false)
                return
            }
            
            let requestData: [String: Any] = [
                "id": request.id,
                "vehicleID": request.vehicleID,
                "vehicleName": request.vehicleName,
                "dueDate": Timestamp(date: request.dueDate),
                "serviceType": request.serviceType,
                "status": request.status
            ]
            
            self.db.collection("maintenanceRequests").document(request.id).setData(requestData, merge: true) { error in
                if let error = error {
                    print("❌ Firestore Write Error: \(error.localizedDescription)")
                    completion(false)
                } else {
                    print("✅ Successfully saved maintenance request for \(request.vehicleID)")
                    completion(true)
                }
            }
        }
    }
    
    func fetchMaintenanceRequests(completion: @escaping ([MaintenanceRequestModel]) -> Void) {
        db.collection("maintenanceRequests").addSnapshotListener { snapshot, error in
            if let error = error {
                print("❌ Error fetching maintenance requests: \(error.localizedDescription)")
                completion([])
                return
            }
            
            guard let documents = snapshot?.documents else {
                print("❌ No maintenance request documents found.")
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
                    serviceType: serviceType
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
            if let error = error {
                print("❌ Error updating maintenance request status: \(error.localizedDescription)")
                completion(false)
            } else {
                print("✅ Maintenance request status updated to \(newStatus)")
                completion(true)
            }
        }
    }
}

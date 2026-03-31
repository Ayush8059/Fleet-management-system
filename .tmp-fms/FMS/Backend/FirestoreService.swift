//
//  FirestoreService.swift
//  FMS
//

import Foundation
import FirebaseFirestore
import FirebaseStorage
import UIKit

class FirestoreService {

    static let shared = FirestoreService()
    private let db = Firestore.firestore()
    private let storage = Storage.storage()

    private init() {}

    // MARK: ---------------------------------------------------
    // MARK: Generic Codable Helpers (NEW - from Code 1)
    // MARK: ---------------------------------------------------

    private func fetch<T: Codable>(collection: String) async throws -> [T] {
        let snapshot = try await db.collection(collection).getDocuments()
        return snapshot.documents.compactMap { try? $0.data(as: T.self) }
    }

    private func save<T: Codable>(path: String, id: String, data: T) async throws {
        try db.collection(path).document(id).setData(from: data, merge: true)
    }

    // MARK: ---------------------------------------------------
    // MARK: DRIVER MANAGEMENT
    // MARK: ---------------------------------------------------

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

        db.collection("drivers")
            .document(driver.id.uuidString)
            .setData(driverData, merge: true) { error in
                completion(error)
            }
    }

    func fetchDrivers(completion: @escaping ([Driver]) -> Void) {

        db.collection("drivers").getDocuments { snapshot, error in

            guard let documents = snapshot?.documents, error == nil else {
                completion([])
                return
            }

            let drivers = documents.compactMap { doc -> Driver? in

                let data = doc.data()

                let driverStatus =
                Driver.DriverStatus(rawValue: data["driverStatus"] as? String ?? "available")
                ?? .available

                let vehicleTypes =
                (data["vehicleType"] as? [String])?.compactMap {
                    VehicleType(rawValue: $0)
                } ?? []

                let ageValue =
                data["age"] as? String
                ?? (data["age"] as? Int).map(String.init)
                ?? ""

                let traveledDistance =
                data["distanceTraveled"] as? String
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

            guard error == nil,
                  let data = snapshot?.data() else {
                completion(nil)
                return
            }

            let vehicleTypes =
            (data["vehicleType"] as? [String])?.compactMap {
                VehicleType(rawValue: $0)
            } ?? []

            let driver = Driver(
                id: UUID(uuidString: data["id"] as? String ?? "") ?? UUID(),
                name: data["name"] as? String ?? "",
                age: String(data["age"] as? Int ?? 0),
                address: data["address"] as? String ?? "",
                mobileNumber: data["mobileNumber"] as? String ?? "",
                driverStatus: Driver.DriverStatus(rawValue: data["driverStatus"] as? String ?? "available") ?? .available,
                email: data["email"] as? String ?? "",
                licenseID: data["licenseID"] as? String ?? "",
                vehicleType: vehicleTypes,
                totalTrips: data["totalTrips"] as? Int ?? 0,
                experienceInYears: data["experienceInYears"] as? Int ?? 0,
                istanceTraveled: data["distanceTraveled"] as? String ?? "0 km"
            )

            completion(driver)
        }
    }

    func updateDriverAvailability(driverID: String, isAvailable: Bool,
                                  completion: @escaping (Bool, String?) -> Void) {

        let status = isAvailable ? "available" : "unavailable"

        db.collection("drivers")
            .document(driverID)
            .updateData(["driverStatus": status]) { error in

                completion(error == nil, error?.localizedDescription)
            }
    }

    func deleteDriver(driverID: String,
                      completion: @escaping (Bool, String?) -> Void) {

        db.collection("drivers")
            .document(driverID)
            .delete { error in

                completion(error == nil, error?.localizedDescription)
            }
    }

    // MARK: ---------------------------------------------------
    // MARK: VEHICLES
    // MARK: ---------------------------------------------------

    func saveVehicle(vehicle: Vehicle,
                     completion: @escaping (Bool, String?) -> Void) {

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

        db.collection("vehicles")
            .document(vehicle.id.uuidString)
            .setData(vehicleData, merge: true) { error in

                completion(error == nil, error?.localizedDescription)
            }
    }

    func fetchVehicles(completion: @escaping ([Vehicle]) -> Void) {

        db.collection("vehicles").getDocuments { snapshot, error in

            guard let documents = snapshot?.documents, error == nil else {
                completion([])
                return
            }

            let vehicles = documents.compactMap { doc -> Vehicle? in

                let data = doc.data()

                return Vehicle(
                    id: UUID(uuidString: data["id"] as? String ?? "") ?? UUID(),
                    vehicleName: data["vehicleName"] as? String ?? "",
                    year: data["year"] as? Int ?? 0,
                    vehicleType: VehicleType(rawValue: data["vehicleType"] as? String ?? "car") ?? .car,
                    totalTrips: data["totalTrips"] as? String ?? "0",
                    status: VehicleStatus(rawValue: data["status"] as? String ?? "available") ?? .available,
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

    // MARK: ---------------------------------------------------
    // MARK: MAINTENANCE REQUESTS
    // MARK: ---------------------------------------------------

    func checkMaintenanceExists(vehicleID: String) async throws -> (Bool, String?) {

        let snapshot = try await db.collection("maintenanceRequests")
            .whereField("vehicleID", isEqualTo: vehicleID)
            .getDocuments()

        if let doc = snapshot.documents.first {
            return (true, doc.data()["status"] as? String)
        }

        return (false, nil)
    }

    func checkIfMaintenanceRequestExists(vehicleID: String,
                                          completion: @escaping (Bool, String?) -> Void) {

        db.collection("maintenanceRequests")
            .whereField("vehicleID", isEqualTo: vehicleID)
            .getDocuments { snapshot, _ in

                if let doc = snapshot?.documents.first {
                    completion(true, doc.data()["status"] as? String)
                } else {
                    completion(false, nil)
                }
            }
    }

    func submitMaintenanceRequest(_ request: MaintenanceRequestModel) async throws {

        try await save(path: "maintenanceRequests",
                       id: request.id,
                       data: request)

        if request.maintenanceType == .unscheduled &&
            request.priority == .high {

            try await db.collection("vehicles")
                .document(request.vehicleID)
                .updateData(["status": "inMaintenance"])
        }
    }

    func fetchMaintenanceRequests(
        completion: @escaping ([MaintenanceRequestModel]) -> Void
    ) {

        db.collection("maintenanceRequests")
            .addSnapshotListener { snapshot, _ in

                let requests =
                snapshot?.documents.compactMap {
                    try? $0.data(as: MaintenanceRequestModel.self)
                } ?? []

                DispatchQueue.main.async {
                    completion(requests)
                }
            }
    }

    // MARK: ---------------------------------------------------
    // MARK: MAINTENANCE PHOTO UPLOAD (NEW)
    // MARK: ---------------------------------------------------

    func uploadMaintenancePhoto(image: UIImage,
                                requestID: String,
                                isBefore: Bool) async throws -> String {

        guard let data = image.jpegData(compressionQuality: 0.5) else {
            throw NSError(domain: "AppError", code: -1)
        }

        let fileName = isBefore ? "before.jpg" : "after.jpg"

        let ref = storage.reference()
            .child("maintenance_logs/\(requestID)/\(fileName)")

        _ = try await ref.putDataAsync(data)

        return try await ref.downloadURL().absoluteString
    }

    // MARK: ---------------------------------------------------
    // MARK: INVENTORY
    // MARK: ---------------------------------------------------

    func fetchInventoryItems(completion: @escaping ([InventoryItem]) -> Void) {

        db.collection("inventory").addSnapshotListener { snapshot, _ in

            let items =
            snapshot?.documents.compactMap { doc -> InventoryItem? in

                let data = doc.data()

                return InventoryItem(
                    id: data["id"] as? String ?? doc.documentID,
                    name: data["name"] as? String ?? "",
                    quantity: data["quantity"] as? Int ?? 0,
                    price: data["price"] as? Double ?? 0.0,
                    status: data["status"] as? String ?? "Available"
                )
            } ?? []

            DispatchQueue.main.async {
                completion(items)
            }
        }
    }

    // MARK: ---------------------------------------------------
    // MARK: TRIPS
    // MARK: ---------------------------------------------------

    func fetchCompletedTrips(completion: @escaping ([Trip]) -> Void) {

        db.collection("trips")
            .whereField("status", isEqualTo: "Completed")
            .getDocuments { snapshot, _ in

                let trips =
                snapshot?.documents.compactMap {
                    try? $0.data(as: Trip.self)
                } ?? []

                completion(trips)
            }
    }

    func deleteTrip(tripID: String,
                    completion: @escaping (Bool, String?) -> Void) {

        db.collection("trips")
            .document(tripID)
            .delete { error in

                completion(error == nil, error?.localizedDescription)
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

        db.collection("trips")
            .document(trip.id.uuidString)
            .setData(tripData, merge: true) { error in

                if let error = error {
                    completion(false, error.localizedDescription)
                } else {
                    completion(true, nil)
                }
            }
    }
    func deleteVehicle(vehicleID: String, completion: @escaping (Bool, String?) -> Void) {

        db.collection("vehicles")
            .document(vehicleID)
            .delete { error in

                if let error = error {
                    completion(false, error.localizedDescription)
                } else {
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
                print("✅ Trip successfully added")
                completion(true, nil)
            }
        }
    }
    func fetchTrips(completion: @escaping ([Trip]) -> Void) {
        db.collection("trips").addSnapshotListener { snapshot, error in
            guard let documents = snapshot?.documents, error == nil else {
                print("❌ Error fetching trips")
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
    func fetchUpcomingTripsForDriver(driverID: String, completion: @escaping ([Trip]) -> Void) {
        db.collection("trips")
            .whereField("driver", isEqualTo: driverID)
            .order(by: "startDate", descending: false)
            .getDocuments { snapshot, error in

                guard let documents = snapshot?.documents, error == nil else {
                    print("❌ Error fetching driver trips")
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
    
    func addInventoryItem(_ item: InventoryItem, completion: @escaping (Bool, Error?) -> Void) {
        
        let itemData: [String: Any] = [
            "id": item.id,
            "name": item.name,
            "quantity": item.quantity,
            "price": item.price,
            "status": item.status
        ]
        
        db.collection("inventory")
            .document(item.id)
            .setData(itemData, merge: true) { error in
                
                if let error = error {
                    print("❌ Error adding inventory item: \(error.localizedDescription)")
                    completion(false, error)
                } else {
                    print("✅ Inventory item added successfully")
                    completion(true, nil)
                }
            }
    }

    func deleteInventoryItem(itemID: String, completion: @escaping (Bool, Error?) -> Void) {
        db.collection("inventory")
            .document(itemID)
            .delete { error in
                if let error = error {
                    print("❌ Error deleting inventory item: \(error.localizedDescription)")
                    completion(false, error)
                } else {
                    print("✅ Inventory item deleted successfully")
                    completion(true, nil)
                }
            }
    }
    
}

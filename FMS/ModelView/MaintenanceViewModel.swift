//
//  MaintenanceViewModel.swift
//  FMS
//
//  ViewModel for maintenance assignments, approval flows, and work order management.
//

import Foundation
import FirebaseFirestore

class MaintenanceViewModel: ObservableObject {
    @Published var assignments: [MaintenanceAssignment] = []
    @Published var inspections: [Inspection] = []
    @Published var personnelList: [MaintenancePersonnel] = []
    
    private let db = Firestore.firestore()
    
    init() {
        fetchAssignments()
        fetchInspections()
        fetchMaintenancePersonnel()
    }
    
    // MARK: - Fetch All Maintenance Assignments
    
    func fetchAssignments() {
        db.collection("maintenanceAssignments")
            .order(by: "createdAt", descending: true)
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self = self else { return }
                
                if error != nil {
                    // print("❌ Error fetching assignments: \(error.localizedDescription)")
                    return
                }
                
                guard let documents = snapshot?.documents else { return }
                
                DispatchQueue.main.async {
                    self.assignments = documents.compactMap { doc -> MaintenanceAssignment? in
                        let data = doc.data()
                        
                        let createdAt: Date
                        if let timestamp = data["createdAt"] as? Timestamp {
                            createdAt = timestamp.dateValue()
                        } else {
                            createdAt = Date()
                        }
                        
                        return MaintenanceAssignment(
                            id: doc.documentID,
                            vehicleID: data["vehicleID"] as? String ?? "",
                            vehicleName: data["vehicleName"] as? String ?? "",
                            driverName: data["driverName"] as? String,
                            assignedPersonnelID: data["assignedPersonnelID"] as? String ?? "",
                            assignedPersonnelName: data["assignedPersonnelName"] as? String ?? "",
                            priority: RequestPriority(rawValue: data["priority"] as? String ?? "Medium") ?? .medium,
                            status: MaintenanceTaskStatus(rawValue: data["status"] as? String ?? "Pending") ?? .pending,
                            estimatedCompletionTime: data["estimatedCompletionTime"] as? String ?? "—",
                            issueDescription: data["issueDescription"] as? String,
                            createdAt: createdAt
                        )
                    }
                }
            }
    }
    
    // MARK: - Fetch All Inspections
    
    func fetchInspections() {
        db.collection("inspections")
            .order(by: "createdAt", descending: true)
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self = self else { return }
                
                if error != nil {
                    // print("❌ Error fetching inspections: \(error.localizedDescription)")
                    return
                }
                
                guard let documents = snapshot?.documents else { return }
                
                DispatchQueue.main.async {
                    self.inspections = documents.compactMap { doc -> Inspection? in
                        let data = doc.data()
                        
                        // Parse checklist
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
                    }
                }
            }
    }
    
    // MARK: - Fetch Maintenance Personnel
    
    func fetchMaintenancePersonnel() {
        db.collection("maintenance").getDocuments { [weak self] snapshot, error in
            guard let documents = snapshot?.documents, error == nil else {
                // print("❌ Error fetching maintenance personnel: \(error?.localizedDescription ?? "")")
                return
            }
            
            DispatchQueue.main.async {
                self?.personnelList = documents.compactMap { doc -> MaintenancePersonnel? in
                    let data = doc.data()
                    return MaintenancePersonnel(
                        id: data["id"] as? String ?? doc.documentID,
                        name: data["name"] as? String ?? "Unknown",
                        email: data["email"] as? String ?? "",
                        status: data["status"] as? String ?? "available",
                        assignedRequests: data["assignedRequests"] as? Int ?? 0,
                        address: data["address"] as? String,
                        latitude: (data["addressLatitude"] as? Double) ?? (data["latitude"] as? Double),
                        longitude: (data["addressLongitude"] as? Double) ?? (data["longitude"] as? Double)
                    )
                }
            }
        }
    }
    
    // MARK: - Auto-Assign Personnel (Least Workload)
    
    func autoAssignPersonnel() -> MaintenancePersonnel? {
        let available = personnelList.filter { $0.status == "available" }
        return available.min(by: { $0.assignedRequests < $1.assignedRequests })
    }
    
    // MARK: - Create Maintenance Assignment
    
    func createAssignment(
        vehicleID: String,
        vehicleName: String,
        driverName: String? = nil,
        personnelID: String,
        personnelName: String,
        priority: RequestPriority,
        estimatedTime: String,
        issueDescription: String? = nil,
        completion: @escaping (Bool) -> Void
    ) {
        var assignmentData: [String: Any] = [
            "vehicleID": vehicleID,
            "vehicleName": vehicleName,
            "assignedPersonnelID": personnelID,
            "assignedPersonnelName": personnelName,
            "priority": priority.rawValue,
            "status": MaintenanceTaskStatus.pending.rawValue,
            "estimatedCompletionTime": estimatedTime,
            "createdAt": Timestamp()
        ]
        
        if let dName = driverName {
            assignmentData["driverName"] = dName
        }
        
        if let issue = issueDescription {
            assignmentData["issueDescription"] = issue
        }
        
        db.collection("maintenanceAssignments").addDocument(data: assignmentData) { error in
            if error != nil {
                // print("❌ Error creating assignment: \(error.localizedDescription)")
                completion(false)
            } else {
                // print("✅ Maintenance assignment created")
                
                // Send notification to maintenance personnel
                NotificationViewModel.sendNotification(
                    type: .newWorkOrderAssigned,
                    title: "New Work Order",
                    message: "Vehicle \(vehicleName) has been assigned to you for maintenance.",
                    recipientRole: "maintenance",
                    recipientID: personnelID,
                    relatedID: vehicleID
                )
                
                // Increment assigned requests count
                self.db.collection("maintenance").document(personnelID).updateData([
                    "assignedRequests": FieldValue.increment(Int64(1))
                ])
                
                completion(true)
            }
        }
    }
    
    // MARK: - Update Assignment Status (Approval Flow)
    
    func updateAssignmentStatus(assignmentID: String, newStatus: MaintenanceTaskStatus, completion: (() -> Void)? = nil) {
        db.collection("maintenanceAssignments").document(assignmentID).updateData([
            "status": newStatus.rawValue
        ]) { error in
            if error != nil {
                // print("❌ Error updating assignment status: \(error.localizedDescription)")
            } else {
                // print("✅ Assignment status updated to \(newStatus.rawValue)")
                
                // If rejected, notify fleet manager
                if newStatus == .rejected {
                    NotificationViewModel.sendNotification(
                        type: .maintenanceRejected,
                        title: "Maintenance Rejected",
                        message: "A maintenance assignment has been rejected by the personnel.",
                        recipientRole: "fleetmanager"
                    )
                }
                
                // If completed, notify fleet manager
                if newStatus == .completed {
                    NotificationViewModel.sendNotification(
                        type: .maintenanceCompleted,
                        title: "Maintenance Completed",
                        message: "A maintenance task has been marked as completed.",
                        recipientRole: "fleetmanager"
                    )
                }
                
                completion?()
            }
        }
    }
    
    // MARK: - Update Inspection Status
    
    func updateInspectionStatus(inspectionID: String, tripID: String, status: String, checklist: [ChecklistItem]? = nil, completion: (() -> Void)? = nil) {
        var updateData: [String: Any] = [
            "status": status,
            "completedAt": Timestamp()
        ]
        
        if let cl = checklist {
            let clData = cl.map { ["item": $0.item, "status": $0.status] }
            updateData["checklist"] = clData
        }
        
        db.collection("inspections").document(inspectionID).updateData(updateData) { error in
            if error != nil {
                // print("❌ Error updating inspection status: \(error.localizedDescription)")
            } else {
                // print("✅ Inspection \(status)")
                
                // If Approved, send trip directly to driver start phase
                if status == "approved" {
                    self.db.collection("trips").document(tripID).updateData([
                        "status": "ready_for_start",
                        "inspectionStatus": "approved"
                    ])
                    
                    // Notify Driver directly (skip manager re-approval step)
                    self.db.collection("trips").document(tripID).getDocument { tripDoc, _ in
                        let tripData = tripDoc?.data()
                        let driverID = tripData?["driver"] as? String ?? ""
                        if !driverID.isEmpty {
                            NotificationViewModel.sendNotification(
                                type: .newTripAssigned,
                                title: "Vehicle Inspection Approved",
                                message: "Your pre-trip inspection is approved. You can now start the trip.",
                                recipientRole: "driver",
                                recipientID: driverID,
                                relatedID: tripID
                            )
                        }
                    }

                    // Keep fleet manager informed, but no action required
                    NotificationViewModel.sendNotification(
                        type: .maintenanceCompleted,
                        title: "Vehicle Inspection Approved",
                        message: "Pre-trip inspection for trip \(tripID.prefix(6)) is approved. Driver can now start.",
                        recipientRole: "fleetmanager",
                        relatedID: tripID
                    )
                } else if status == "rejected" {
                    self.db.collection("trips").document(tripID).updateData([
                        "status": "inspection_failed",
                        "inspectionStatus": "rejected"
                    ])
                    
                    // Notify Fleet Manager
                    NotificationViewModel.sendNotification(
                        type: .maintenanceRejected,
                        title: "Inspection Failed",
                        message: "A pre-trip inspection for trip \(tripID.prefix(6)) has been rejected.",
                        recipientRole: "fleetmanager"
                    )
                }
                
                // If it was a POST-inspection and approved, set vehicle back to available
                self.db.collection("inspections").document(inspectionID).getDocument { doc, _ in
                    if let data = doc?.data(), data["type"] as? String == "post", status == "approved" {
                        if let vehicleID = data["vehicleId"] as? String {
                            self.db.collection("vehicles").document(vehicleID).updateData([
                                "status": "available"
                            ])
                        }
                    }
                }
                
                completion?()
            }
        }
    }
    
    // MARK: - Auto-assign on Vehicle Add (Not Maintained)
    
    func autoAssignMaintenanceForVehicle(vehicleID: String, vehicleName: String, completion: @escaping (Bool) -> Void) {
        fetchMaintenancePersonnel()
        
        // Small delay to ensure personnel list is fetched
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            guard let self = self,
                  let personnel = self.autoAssignPersonnel() else {
                // print("⚠️ No maintenance personnel available for auto-assign")
                completion(false)
                return
            }
            
            self.createAssignment(
                vehicleID: vehicleID,
                vehicleName: vehicleName,
                personnelID: personnel.id,
                personnelName: personnel.name,
                priority: .medium,
                estimatedTime: "2 hours",
                completion: completion
            )
        }
    }
}

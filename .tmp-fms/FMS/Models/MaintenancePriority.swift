//
//  MaintenanceModels.swift
//  FMS
//
//  Created by Garvit Pareek on 17/03/2026.
//


import Foundation
import FirebaseFirestore

// MARK: - Enums
enum MaintenancePriority: String, Codable, CaseIterable {
    case high = "High"
    case medium = "Medium"
    case low = "Low"
}

enum MaintenanceType: String, Codable, CaseIterable {
    case scheduled = "Scheduled"
    case unscheduled = "Unscheduled"
}

enum MaintenanceStatus: String, Codable, CaseIterable {
    case pending = "Pending"
    case inProgress = "In Progress"
    case completed = "Completed"
    case rejected = "Rejected"
}

// MARK: - Supporting Structs
struct MaintenanceChecklist: Codable {
    var fluidLevelsChecked: Bool = false
    var filtersReplaced: Bool = false
    var systemDiagnosticsPassed: Bool = false
}

struct MaintenancePart: Codable, Identifiable {
    var id: String // Corresponds to Inventory collection ID
    var name: String
    var price: Double
    var quantity: Int
}

// MARK: - Main Model
struct MaintenanceRequestModel: Identifiable, Codable {
    var id: String
    var vehicleID: String
    var vehicleName: String
    
    // 1. Initial Request Info
    var reportedBy: String // Name of Driver or Fleet Manager
    var reportedById: String // UID of the reporter
    var reportedAt: Date
    var maintenanceType: MaintenanceType
    var priority: MaintenancePriority
    var serviceType: String // e.g., "Tire Rotation", "Engine Noise"
    var dueDate: Date // "Scheduled For" date
    var status: MaintenanceStatus
    var issueDescription: String
    
    // 2. Technician Assessment & Work Order (Updated during In Progress)
    var technicianNotes: String?
    var causeIdentified: Bool = false
    var partsAvailabilityConfirmed: Bool = false
    var repairNotes: String?
    var checklist: MaintenanceChecklist?
    
    // 3. Media (Requires Firebase Storage)
    var beforePhotoURL: String?
    var afterPhotoURL: String?
    
    // 4. Billing & Inventory closure
    var replacedParts: [MaintenancePart]?
    var totalCost: Double?
}

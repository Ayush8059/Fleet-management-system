//
//  AddEditDriverView.swift
//  FMS
//

import SwiftUI
import FirebaseAuth
import FirebaseFirestore

struct AddEditDriverView: View {
    
    @ObservedObject var viewModel: DriverViewModel
    @Environment(\.dismiss) var dismiss
    
    @State private var driver: Driver
    @State private var email: String = ""
    @State private var age: String = ""
    @State private var address: String = ""
    @State private var vehicleType: String = ""
    @State private var experienceInYears: String = ""
    @State private var distanceTraveled: String = "0 km"
    
    @State private var isCreatingUser: Bool = false
    @State private var errorMessage: String?
    @State private var isEditing: Bool = false
    @State private var showSuccessAlert = false
    
    // ADDED
    @State private var showDeleteAlert = false
    @State private var isDeleting = false
    
    // MARK: VALIDATION
    var isFormValid: Bool {
        
        if let ageInt = Int(age), ageInt < 18 {
            errorMessage = "Age must be at least 18."
            return false
        }
        
        if let expInt = Int(experienceInYears), expInt <= 0 {
            errorMessage = "Experience must be at least 1 year."
            return false
        }
        
        if driver.mobileNumber.count != 10 {
            errorMessage = "Mobile number must be 10 digits."
            return false
        }
        
        let normalizedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return !driver.name.isEmpty &&
        !age.isEmpty &&
        !address.isEmpty &&
        !vehicleType.isEmpty &&
        !normalizedEmail.isEmpty
    }
    
    // MARK: INIT
    init(viewModel: DriverViewModel, driver: Driver?) {
        
        self.viewModel = viewModel
        
        _driver = State(initialValue: driver ?? Driver(
            id: UUID(),
            name: "",
            age: "",
            address: "",
            mobileNumber: "",
            driverStatus: .available,
            email: "",
            licenseID: "",
            vehicleType: [],
            totalTrips: 0,
            experienceInYears: 0,
            istanceTraveled: "0 km"
        ))
        
        _email = State(initialValue: (driver?.email ?? "").lowercased())
        _age = State(initialValue: driver?.age ?? "")
        _address = State(initialValue: driver?.address ?? "")
        _vehicleType = State(initialValue: driver?.vehicleType.first?.rawValue ?? "")
        _experienceInYears = State(initialValue: driver != nil ? "\(driver!.experienceInYears)" : "")
        _isEditing = State(initialValue: driver != nil)
    }
    
    // MARK: UI
    var body: some View {
        
        NavigationView {
            
            Form {
                
                Section(header: Text("Driver Details")) {
                    
                    TextField("Name", text: $driver.name)
                    
                    TextField("Age", text: $age)
                        .keyboardType(.numberPad)
                    
                    TextField("Address", text: $address)
                    
                    TextField("Mobile Number", text: $driver.mobileNumber)
                        .keyboardType(.numberPad)
                    
                    TextField("License ID", text: $driver.licenseID)
                        .keyboardType(.numberPad)
                }
                
                Section(header: Text("Vehicle & Experience")) {
                    
                    Picker("Vehicle Type", selection: $vehicleType) {
                        
                        ForEach(["Car","Truck","Mini Truck"], id: \.self) {
                            Text($0)
                        }
                    }
                    
                    TextField("Experience (Years)", text: $experienceInYears)
                        .keyboardType(.numberPad)
                }
                
                Section(header: Text("Login Credentials")) {
                    
                    TextField("Email", text: Binding(
                        get: { email },
                        set: { email = $0.lowercased() } // force lowercase as user types
                    ))
                    .keyboardType(.emailAddress)
                    .disabled(isEditing)
                }
                
                if let errorMessage = errorMessage {
                    
                    Text(errorMessage)
                        .foregroundColor(.red)
                }
                
                // ADDED DELETE SECTION
                if isEditing {
                    
                    Section {
                        
                        Button(role: .destructive) {
                            showDeleteAlert = true
                        } label: {
                            HStack {
                                Spacer()
                                Text("Delete Driver")
                                Spacer()
                            }
                        }
                        
                    }
                }
            }
            
            .navigationTitle(isEditing ? "Edit Driver" : "Add Driver")
            
            .toolbar {
                
                ToolbarItem(placement: .navigationBarLeading) {
                    
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    
                    if isCreatingUser {
                        
                        ProgressView()
                        
                    } else {
                        
                        Button("Save") {
                            saveDriver()
                        }
                        .disabled(!isFormValid)
                    }
                }
            }
            
            .alert("Success",
                   isPresented: $showSuccessAlert) {
                
                Button("OK") {
                    dismiss()
                }
                
            } message: {
                
                Text("Driver created. Password setup email sent.")
            }
            
            // ADDED DELETE ALERT
            .alert("Delete Driver",
                   isPresented: $showDeleteAlert) {
                
                Button("Delete", role: .destructive) {
                    deleteDriver()
                }
                
                Button("Cancel", role: .cancel) { }
                
            } message: {
                
                Text("Are you sure you want to delete this driver? This action cannot be undone.")
            }
        }
    }
    
    // MARK: SAVE DRIVER
    private func saveDriver() {
        
        isCreatingUser = true
        
        let normalizedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        
        if !isEditing {
            
            // create account with temporary password
            Auth.auth().createUser(
                withEmail: normalizedEmail,
                password: UUID().uuidString
            ) { authResult, error in
                
                if let error = error {
                    
                    errorMessage = error.localizedDescription
                    isCreatingUser = false
                    return
                }
                
                guard let uid = authResult?.user.uid else { return }
                
                // send password reset email
                Auth.auth().sendPasswordReset(withEmail: normalizedEmail) { error in
                    
                    if let error = error {
                        print("Reset email error:", error.localizedDescription)
                    }
                }
                
                saveDriverData(userID: uid, normalizedEmail: normalizedEmail)
            }
            
        } else {
            
            saveDriverData(userID: driver.id.uuidString, normalizedEmail: normalizedEmail)
        }
    }
    
    // MARK: SAVE DRIVER DATA
    private func saveDriverData(userID: String, normalizedEmail: String) {
        
        let db = Firestore.firestore()
        
        let createdAt = Timestamp()
        
        // DRIVER COLLECTION
        let driverData: [String: Any] = [
            "id": userID,
            "uid": userID,
            "userId": userID,
            "name": driver.name,
            "email": normalizedEmail,
            "age": age,
            "address": address,
            "mobileNumber": driver.mobileNumber,
            "licenseID": driver.licenseID,
            "vehicleType": [vehicleType],
            "driverStatus": driver.driverStatus.rawValue,
            "experienceInYears": Int(experienceInYears) ?? 0,
            "distanceTraveled": distanceTraveled,
            "totalTrips": 0,
            "role": "driver",
            "createdAt": createdAt
        ]
        
        // USERS COLLECTION
        let userData: [String: Any] = [
            "uid": userID,
            "name": driver.name,
            "email": normalizedEmail,
            "role": "driver",
            "createdAt": createdAt
        ]
        
        let batch = db.batch()
        
        let driverRef = db.collection("drivers").document(userID)
        let userRef = db.collection("users").document(userID)
        
        batch.setData(driverData, forDocument: driverRef, merge: true)
        batch.setData(userData, forDocument: userRef, merge: true)
        
        batch.commit { error in
            
            DispatchQueue.main.async {
                
                isCreatingUser = false
                
                if let error = error {
                    errorMessage = "Failed to save driver: \(error.localizedDescription)"
                } else {
                    showSuccessAlert = true
                    viewModel.fetchDrivers()
                }
            }
        }
    }
    
    // ADDED DELETE DRIVER FUNCTION
    private func deleteDriver() {
        
        isDeleting = true
        
        let db = Firestore.firestore()
        let normalizedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        
        let driverQuery = db.collection("drivers")
            .whereField("email", isEqualTo: normalizedEmail)
        
        driverQuery.getDocuments { snapshot, error in
            
            if let error = error {
                DispatchQueue.main.async {
                    self.errorMessage = error.localizedDescription
                    self.isDeleting = false
                }
                return
            }
            
            guard let document = snapshot?.documents.first else {
                DispatchQueue.main.async {
                    self.errorMessage = "Driver not found."
                    self.isDeleting = false
                }
                return
            }
            
            let userID = document.documentID
            
            let batch = db.batch()
            
            let driverRef = db.collection("drivers").document(userID)
            let userRef = db.collection("users").document(userID)
            
            batch.deleteDocument(driverRef)
            batch.deleteDocument(userRef)
            
            batch.commit { error in
                
                DispatchQueue.main.async {
                    
                    self.isDeleting = false
                    
                    if let error = error {
                        self.errorMessage = "Failed to delete driver: \(error.localizedDescription)"
                    } else {
                        self.viewModel.fetchDrivers()
                        self.dismiss()
                    }
                }
            }
        }
    }
}

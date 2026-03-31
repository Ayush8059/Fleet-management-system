import SwiftUI
import FirebaseAuth
import FirebaseFirestore
import Speech
import AVFoundation

// MARK: - Speech Recognizer (ADDED)
class SpeechRecognizer: ObservableObject {
    
    private let recognizer = SFSpeechRecognizer()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()
    
    @Published var recognizedText = ""
    
    func startRecording() {
        
        recognizedText = ""
        
        let audioSession = AVAudioSession.sharedInstance()
        
        do {
            try audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
            try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            print("Audio session error:", error)
            return
        }
        
        request = SFSpeechAudioBufferRecognitionRequest()
        
        guard let request = request else { return }
        
        let inputNode = audioEngine.inputNode
        
        request.shouldReportPartialResults = true
        
        task = recognizer?.recognitionTask(with: request) { result, error in
            
            if let result = result {
                DispatchQueue.main.async {
                    self.recognizedText = result.bestTranscription.formattedString
                }
            }
        }
        
        let recordingFormat = inputNode.outputFormat(forBus: 0)
        
        inputNode.removeTap(onBus: 0)   // ⭐ IMPORTANT
        
        inputNode.installTap(
            onBus: 0,
            bufferSize: 1024,
            format: recordingFormat
        ) { buffer, _ in
            request.append(buffer)
        }
        
        audioEngine.prepare()
        
        do {
            try audioEngine.start()
        } catch {
            print("Audio engine start error:", error)
        }
    }
    
    func stopRecording() {
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)   // IMPORTANT
        request?.endAudio()
    }
}

// MARK: - MAIN VIEW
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
    
    // ADDED DELETE
    @State private var showDeleteAlert = false
    @State private var isDeleting = false
    
    // MARK: 🎤 VOICE STATES (ADDED)
    @StateObject private var speech = SpeechRecognizer()
    @State private var recordingField: String? = nil
    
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
        !driver.address.isEmpty &&
        !vehicleType.isEmpty &&
        !normalizedEmail.isEmpty
    }
    
    // MARK: INIT
    init(viewModel: DriverViewModel, driver: Driver?) {
        
        self.viewModel = viewModel
        
        _driver = State(initialValue: driver ?? Driver(
            id: "",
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
                    
                    voiceField("Name", text: $driver.name, field: "name")
                        .id(isEditing ? "edit_name" : "add_name")
                    
                    TextField("Age", text: $age)
                        .keyboardType(.numberPad)
                    
                    voiceField("Address", text: $driver.address, field: "address")
                        .id(isEditing ? "edit_address" : "add_address")
                    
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
                        set: { email = $0.lowercased() }
                    ))
                    .keyboardType(.emailAddress)
                    .disabled(isEditing)
                }
                
                if let errorMessage = errorMessage {
                    Text(errorMessage).foregroundColor(.red)
                }
                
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
            .navigationBarBackButtonHidden(true)
            
            .toolbar {
                
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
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
            
            .alert("Success", isPresented: $showSuccessAlert) {
                Button("OK") { dismiss() }
            } message: {
                Text("Driver created. Password setup email sent.")
            }
            
            .alert("Delete Driver", isPresented: $showDeleteAlert) {
                Button("Delete", role: .destructive) {
                    deleteDriver()
                }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("Are you sure you want to delete this driver?")
            }
        }
    }
    
    // MARK: 🎤 VOICE FIELD COMPONENT (ADDED)
    private func voiceField(_ placeholder: String,
                            text: Binding<String>,
                            field: String) -> some View {
        
        HStack {
            TextField(placeholder, text: text)
            
            Button {
                if recordingField == field {
                    speech.stopRecording()
                    text.wrappedValue = speech.recognizedText
                    recordingField = nil
                } else {
                    speech.startRecording()
                    recordingField = field
                }
            } label: {
                Image(systemName: recordingField == field ? "mic.fill" : "mic")
                    .foregroundColor(AppColors.accent)
            }
        }
    }
    
    // ====== ALL YOUR EXISTING FUNCTIONS BELOW (UNCHANGED) ======
    
    private func saveDriver() {
        
        isCreatingUser = true
        
        let normalizedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        
        if !isEditing {
            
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
                
                Auth.auth().sendPasswordReset(withEmail: normalizedEmail)
                
                saveDriverData(userID: uid, normalizedEmail: normalizedEmail)
            }
            
        } else {
            saveDriverData(userID: driver.id, normalizedEmail: normalizedEmail)
        }
    }
    
    private func saveDriverData(userID: String, normalizedEmail: String) {
        
        let db = Firestore.firestore()
        let createdAt = Timestamp()
        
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
                    errorMessage = error.localizedDescription
                } else {
                    showSuccessAlert = true
                    viewModel.fetchDrivers()
                }
            }
        }
    }
    
    private func deleteDriver() {
        
        isDeleting = true
        
        let db = Firestore.firestore()
        let normalizedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        
        db.collection("drivers")
            .whereField("email", isEqualTo: normalizedEmail)
            .getDocuments { snapshot, error in
                
                if let doc = snapshot?.documents.first {
                    
                    let userID = doc.documentID
                    
                    let batch = db.batch()
                    batch.deleteDocument(db.collection("drivers").document(userID))
                    batch.deleteDocument(db.collection("users").document(userID))
                    
                    batch.commit { _ in
                        DispatchQueue.main.async {
                            isDeleting = false
                            viewModel.fetchDrivers()
                            dismiss()
                        }
                    }
                }
            }
    }
}

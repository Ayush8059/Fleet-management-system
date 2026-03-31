import SwiftUI
import Speech
import AVFoundation

struct AddEditVehicleView: View {
    @EnvironmentObject var vehicleViewModel: VehicleViewModel
    @Environment(\.dismiss) private var dismiss
    @StateObject private var maintenanceVM = MaintenanceViewModel()
    
    // 🎤 Voice
    @StateObject private var speech = SpeechRecognizer()
    @State private var recordingField: String? = nil
    
    var vehicle: Vehicle?

    @State private var model: String
    @State private var vin: String
    @State private var type: VehicleType
    @State private var manufactureYear: String
    @State private var rcExpiryDate: Date
    @State private var pollutionExpiryDate: Date
    @State private var insuranceExpiryDate: Date
    @State private var permitExpiryDate: Date
    @State private var chassisNumber: String
    @State private var engineNumber: String
    @State private var isVehicleReady: Bool
    @State private var showConfirmationAlert = false
    @State private var errorMessages: [String: String] = [:]

    let vehicleTypes = VehicleType.allCases

    init(vehicle: Vehicle? = nil) {
        self.vehicle = vehicle
        _model = State(initialValue: vehicle?.vehicleName ?? "")
        _vin = State(initialValue: vehicle?.vin ?? "")
        _type = State(initialValue: vehicle?.vehicleType ?? .car)
        _manufactureYear = State(initialValue: String(vehicle?.year ?? Calendar.current.component(.year, from: Date())))
        _rcExpiryDate = State(initialValue: vehicle?.rcExpiryDate ?? Date())
        _pollutionExpiryDate = State(initialValue: vehicle?.pollutionExpiryDate ?? Date())
        _insuranceExpiryDate = State(initialValue: vehicle?.insuranceExpiryDate ?? Date())
        _permitExpiryDate = State(initialValue: vehicle?.permitExpiryDate ?? Date())
        _chassisNumber = State(initialValue: vehicle?.chassisNumber != nil ? String(vehicle!.chassisNumber) : "")
        _engineNumber = State(initialValue: vehicle?.engineNumber != nil ? String(vehicle!.engineNumber) : "")
        _isVehicleReady = State(initialValue: vehicle?.status != .inMaintenance)
    }

    var isSaveDisabled: Bool {
        model.isEmpty ||
        vin.isEmpty ||
        chassisNumber.isEmpty ||
        engineNumber.isEmpty ||
        manufactureYear.isEmpty
    }

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("INFORMATION").bold().foregroundColor(.gray)) {

                    voiceField("Enter Vehicle's name", text: $model, field: "model")

                    voiceField("Enter identification number", text: $vin, field: "vin")
                        .keyboardType(.numberPad)
                        .onChange(of: vin) { validateField("vin", value: vin) }

                    voiceField("Enter chassis number", text: $chassisNumber, field: "chassis")
                        .keyboardType(.numberPad)
                        .onChange(of: chassisNumber) { validateField("chassisNumber", value: chassisNumber) }

                    voiceField("Enter engine number", text: $engineNumber, field: "engine")
                        .keyboardType(.numberPad)
                        .onChange(of: engineNumber) { validateField("engineNumber", value: engineNumber) }

                    Picker("Select Vehicle Type", selection: $type) {
                        ForEach(vehicleTypes, id: \.self) {
                            Text($0.rawValue.capitalized).tag($0)
                        }
                    }

                    voiceField("Enter manufacturing year", text: $manufactureYear, field: "year")
                        .keyboardType(.numberPad)
                        .onChange(of: manufactureYear) {
                            validateField("manufactureYear", value: manufactureYear)
                        }
                }

                Section(header: Text("DOCUMENT VALIDITY").bold().foregroundColor(.gray)) {
                    DatePicker("RC Expiry Date", selection: $rcExpiryDate, displayedComponents: .date)
                    DatePicker("Pollution Expiry Date", selection: $pollutionExpiryDate, displayedComponents: .date)
                    DatePicker("Insurance Expiry Date", selection: $insuranceExpiryDate, displayedComponents: .date)
                    DatePicker("Permit's Expiry Date", selection: $permitExpiryDate, displayedComponents: .date)
                }

                Section(header: Text("MAINTENANCE STATUS").bold().foregroundColor(.gray)) {
                    Toggle("Vehicle Ready for Use", isOn: $isVehicleReady)
                }
            }
            .navigationTitle(vehicle == nil ? "Add New Vehicle" : "Edit Vehicle")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { validateAndSave() }
                        .disabled(isSaveDisabled)
                }
            }
            .alert(isPresented: $showConfirmationAlert) {
                Alert(
                    title: Text("Success"),
                    message: Text("The vehicle was added successfully"),
                    dismissButton: .default(Text("OK")) { dismiss() }
                )
            }
        }
    }

    // 🎤 Voice Field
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

    // ---- existing functions unchanged ----
    // (validateField + validateAndSave remain exactly same)
    
    
    
   
    func validateField(_ field: String, value: String) {
        
        if value.isEmpty {
            errorMessages[field] = nil
            return
        }

        switch field {
        case "chassisNumber", "engineNumber":
            if !value.allSatisfy({ $0.isNumber }) {
                errorMessages[field] = "❌ Must contain only numbers."
            } else {
                errorMessages[field] = nil
            }

        case "manufactureYear":
            if let yearInt = Int(value), yearInt >= 1900, yearInt <= Calendar.current.component(.year, from: Date()) {
                errorMessages[field] = nil
            } else {
                errorMessages[field] = "❌ Year must be between 1900 and the current year."
            }

        default:
            break
        }
        
    }

    
    
    func validateAndSave() {
      
        validateField("vin", value: vin)
        validateField("chassisNumber", value: chassisNumber)
        validateField("engineNumber", value: engineNumber)
        validateField("manufactureYear", value: manufactureYear)

        if !errorMessages.isEmpty || isSaveDisabled {
            return
        }

        let newVehicle = Vehicle(
            id: vehicle?.id ?? UUID(),
            vehicleName: model,
            year: Int(manufactureYear) ?? Calendar.current.component(.year, from: Date()),
            vehicleType: type,
            totalTrips: vehicle?.totalTrips ?? "0",
            status: isVehicleReady ? .available : .inMaintenance,
            vin: vin,
            rcExpiryDate: rcExpiryDate,
            pollutionExpiryDate: pollutionExpiryDate,
            insuranceExpiryDate: insuranceExpiryDate,
            permitExpiryDate: permitExpiryDate,
            chassisNumber: Int(chassisNumber) ?? 0,
            engineNumber: Int(engineNumber) ?? 0,
            lastMaintenanceKm: vehicle?.lastMaintenanceKm ?? 0
        )

        if vehicle != nil {
            vehicleViewModel.updateVehicle(newVehicle)
        } else {
            vehicleViewModel.addVehicle(newVehicle)
            
            // Auto-assign maintenance if vehicle is not ready
            if !isVehicleReady {
                maintenanceVM.autoAssignMaintenanceForVehicle(
                    vehicleID: newVehicle.id.uuidString,
                    vehicleName: newVehicle.vehicleName
                ) { success in
                    if success {
                        // print("✅ Maintenance auto-assigned for vehicle: \(newVehicle.vehicleName)")
                    }
                }
            }
        }
        showConfirmationAlert = true
    }
}

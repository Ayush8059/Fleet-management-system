import SwiftUI
import MapKit
import CoreLocation
import FirebaseFirestore
import FirebaseAuth

struct StaffListView: View {

    @Environment(\.colorScheme) private var colorScheme
    @StateObject private var viewModel = DriverViewModel()
    @State private var searchText = ""
    @State private var showAddStaff = false
    @State private var selectedRole: StaffSegment
    @State private var maintenanceStaff: [MaintenanceStaffMember] = []

    init(initialRole: StaffSegment = .drivers) {
        _selectedRole = State(initialValue: initialRole)
    }

    private var filteredDrivers: [Driver] {
        if searchText.isEmpty { return viewModel.drivers }
        return viewModel.drivers.filter {
            $0.name.lowercased().contains(searchText.lowercased()) ||
            $0.email.lowercased().contains(searchText.lowercased())
        }
    }

    private var filteredMaintenanceStaff: [MaintenanceStaffMember] {
        if searchText.isEmpty { return maintenanceStaff }
        return maintenanceStaff.filter {
            $0.name.lowercased().contains(searchText.lowercased()) ||
            $0.email.lowercased().contains(searchText.lowercased())
        }
    }

    var body: some View {
        ZStack {
            AppColors.screenBackground(for: colorScheme).ignoresSafeArea()

            VStack(alignment: .leading, spacing: 0) {
                ScreenHeaderView(title: "Staff") {
                    Button {
                        showAddStaff = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.title2)
                            .foregroundColor(AppColors.accent)
                            .padding(12)
                            .background(.ultraThinMaterial, in: Circle())
                            .overlay(
                                Circle()
                                    .stroke(AppColors.cardBorder(for: colorScheme), lineWidth: 1)
                            )
                            .shadow(color: Color.black.opacity(0.03), radius: 4, x: 0, y: 2)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 4)
                .padding(.bottom, 4)

                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)

                    TextField("Search", text: $searchText)
                        .textInputAutocapitalization(.none)
                        .disableAutocorrection(true)
                        .foregroundStyle(.primary)

                    if !searchText.isEmpty {
                        Button(action: { searchText = "" }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(AppColors.cardBackground(for: colorScheme))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(AppColors.cardBorder(for: colorScheme), lineWidth: 1)
                )
                .padding(.horizontal, 16)
                .padding(.bottom, 8)

                Picker("Role", selection: $selectedRole) {
                    Text("Drivers").tag(StaffSegment.drivers)
                    Text("Maintenance").tag(StaffSegment.maintenance)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)
                .padding(.bottom, 8)

                Group {
                    if selectedRole == .drivers {
                        if filteredDrivers.isEmpty {
                            EmptyStaffStateView(roleTitle: "drivers")
                        } else {
                            List {
                                ForEach(filteredDrivers) { driver in
                                    NavigationLink {
                                        DriverDetailsView(selectedDriver: driver)
                                    } label: {
                                        StaffDriverRow(driver: driver)
                                    }
                                    .listRowBackground(Color(.secondarySystemGroupedBackground))
                                }
                                .onDelete { indexSet in
                                    indexSet.map { filteredDrivers[$0] }
                                        .forEach(viewModel.deleteDriver)
                                }
                            }
                            .listStyle(.insetGrouped)
                        }
                    } else {
                        if filteredMaintenanceStaff.isEmpty {
                            EmptyStaffStateView(roleTitle: "maintenance staff")
                        } else {
                            List(filteredMaintenanceStaff) { staff in
                                NavigationLink {
                                    MaintenanceStaffDetailView(staff: staff)
                                } label: {
                                    MaintenanceStaffRow(staff: staff)
                                }
                                .listRowBackground(Color(.secondarySystemGroupedBackground))
                            }
                            .listStyle(.insetGrouped)
                        }
                    }
                }
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showAddStaff) {
            AddStaffView(driverViewModel: viewModel) {
                viewModel.fetchDrivers()
                fetchMaintenanceStaff()
            }
        }
        .onAppear {
            viewModel.fetchDrivers()
            fetchMaintenanceStaff()
        }
    }

    private func fetchMaintenanceStaff() {
        Firestore.firestore().collection("maintenance").getDocuments { snapshot, _ in
            let staff = snapshot?.documents.compactMap { doc -> MaintenanceStaffMember? in
                let data = doc.data()
                return MaintenanceStaffMember(
                    id: data["id"] as? String ?? doc.documentID,
                    name: data["name"] as? String ?? "Unknown",
                    email: data["email"] as? String ?? "",
                    mobileNumber: data["mobileNumber"] as? String ?? "",
                    address: data["address"] as? String ?? "",
                    latitude: (data["addressLatitude"] as? Double) ?? (data["latitude"] as? Double),
                    longitude: (data["addressLongitude"] as? Double) ?? (data["longitude"] as? Double),
                    status: data["status"] as? String ?? "available",
                    specialization: data["specialization"] as? String ?? ""
                )
            } ?? []

            DispatchQueue.main.async {
                maintenanceStaff = staff
            }
        }
    }
}

// Backward-compatible alias for existing references.
typealias DriverListView = StaffListView

enum StaffSegment {
    case drivers
    case maintenance
}

struct MaintenanceStaffMember: Identifiable {
    let id: String
    let name: String
    let email: String
    let mobileNumber: String
    let address: String
    let latitude: Double?
    let longitude: Double?
    let status: String
    let specialization: String
}

private struct StaffDriverRow: View {
    let driver: Driver

    private var statusText: String {
        switch driver.driverStatus {
        case .available: return "Available"
        case .on_trip: return "On Trip"
        default: return "Off Duty"
        }
    }
    
    private var statusColor: Color {
        switch driver.driverStatus {
        case .available: return .green
        case .on_trip: return .orange
        default: return .red
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(statusColor.opacity(0.15))
                    .frame(width: 40, height: 40)
                Image(systemName: "person.circle.fill")
                    .font(.title2)
                    .foregroundColor(AppColors.accent)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(driver.name)
                    .font(.headline)
                Text("Driver")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            HStack(spacing: 6) {
                Circle()
                    .fill(statusColor)
                    .frame(width: 8, height: 8)
                Text(statusText)
                    .font(.caption.weight(.semibold))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(statusColor.opacity(0.12))
            .cornerRadius(8)
        }
        .padding(.vertical, 6)
    }
}

private struct MaintenanceStaffRow: View {
    let staff: MaintenanceStaffMember

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "wrench.and.screwdriver.fill")
                .font(.title3)
                .foregroundStyle(AppColors.accent)
                .frame(width: 30)

            VStack(alignment: .leading, spacing: 4) {
                Text(staff.name)
                    .font(.headline)
                Text("Maintenance")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Text(staff.status.capitalized)
                .font(.caption)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(staff.status.lowercased() == "available" ? Color.green.opacity(0.2) : Color.orange.opacity(0.2))
                .cornerRadius(8)
        }
        .padding(.vertical, 6)
    }
}

private struct EmptyStaffStateView: View {
    let roleTitle: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "person.2.slash")
                .font(.largeTitle)
                .foregroundColor(AppColors.accent)

            Text("No \(roleTitle) found")
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 80)
    }
}

private struct MaintenanceStaffDetailView: View {
    let staff: MaintenanceStaffMember

    var body: some View {
        List {
            Section("Staff") {
                LabeledContent("Name", value: staff.name)
                LabeledContent("Role", value: "Maintenance")
                LabeledContent("Status", value: staff.status.capitalized)
            }

            Section("Contact") {
                LabeledContent("Phone", value: staff.mobileNumber)
                LabeledContent("Email", value: staff.email)
                LabeledContent("Address", value: staff.address.isEmpty ? "—" : staff.address)
            }

            if !staff.specialization.isEmpty {
                Section("Additional") {
                    LabeledContent("Specialization", value: staff.specialization)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Staff Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
    }
}

struct AddStaffView: View {
    @ObservedObject var driverViewModel: DriverViewModel
    var onSave: (() -> Void)? = nil

    @Environment(\.dismiss) private var dismiss

    @State private var name: String = ""
    @State private var phone: String = ""
    @State private var email: String = ""
    @State private var address: String = ""

    @State private var role: StaffRole = .driver

    @State private var licenseID: String = ""
    @State private var vehicleType: String = "Car"
    @State private var experienceInYears: String = ""
    @State private var distanceTraveled: String = "0 km"

    @State private var specialization: String = ""

    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var showSuccessAlert = false

    // 🎤 VOICE STATES (ADDED)
    @StateObject private var speech = SpeechRecognizer()
    @State private var recordingField: String? = nil

    // Maintenance: Maps-style address + coordinates
    @StateObject private var maintenanceAddressSearch = LocationSearchService()
    @State private var showMaintenanceAddressSuggestions = false
    @State private var addressLatitude: Double?
    @State private var addressLongitude: Double?
    @State private var isSelectingMaintenanceAddress = false

    private var normalizedEmail: String {
        email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private var isValidEmail: Bool {
        let emailRegEx = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPred = NSPredicate(format:"SELF MATCHES %@", emailRegEx)
        return emailPred.evaluate(with: normalizedEmail)
    }

    private var isFormValid: Bool {
        let baseValid = !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !phone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && isValidEmail

        if role == .driver {
            return baseValid
                && !licenseID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                && !experienceInYears.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        // Maintenance: must have a work address (coordinates filled on save via geocode if needed)
        return baseValid && !address.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationView {
            Form {
                Section("Staff Details") {

                    // NAME WITH VOICE
                    HStack {
                        TextField("Name", text: $name)

                        Button {
                            if recordingField == "name" {
                                speech.stopRecording()
                                name = speech.recognizedText
                                recordingField = nil
                            } else {
                                speech.startRecording()
                                recordingField = "name"
                            }
                        } label: {
                            Image(systemName: recordingField == "name" ? "mic.fill" : "mic")
                                .foregroundColor(AppColors.accent)
                        }
                    }

                    TextField("Phone", text: $phone)
                        .keyboardType(.phonePad)

                    TextField("Email", text: Binding(
                        get: { email },
                        set: { email = $0.lowercased() }
                    ))
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()

                    if role == .driver {
                        // ADDRESS WITH VOICE (drivers)
                        HStack {
                            TextField("Address", text: $address)

                            Button {
                                if recordingField == "address" {
                                    speech.stopRecording()
                                    address = speech.recognizedText
                                    recordingField = nil
                                } else {
                                    speech.startRecording()
                                    recordingField = "address"
                                }
                            } label: {
                                Image(systemName: recordingField == "address" ? "mic.fill" : "mic")
                                    .foregroundColor(AppColors.accent)
                            }
                        }
                    } else {
                        // Maintenance: search like Maps, store coordinates
                        VStack(alignment: .leading, spacing: 8) {
                            TextField("Search address or place", text: $address)
                                .textInputAutocapitalization(.words)
                                .onChange(of: address) { _, newValue in
                                    if isSelectingMaintenanceAddress {
                                        isSelectingMaintenanceAddress = false
                                        return
                                    }
                                    maintenanceAddressSearch.updateSearch(query: newValue)
                                    showMaintenanceAddressSuggestions = !newValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                }

                            if showMaintenanceAddressSuggestions,
                               !maintenanceAddressSearch.searchResults.isEmpty {
                                ScrollView {
                                    LazyVStack(alignment: .leading, spacing: 0) {
                                        ForEach(Array(maintenanceAddressSearch.searchResults.enumerated()), id: \.offset) { _, result in
                                            Button {
                                                selectMaintenanceAddressSuggestion(result)
                                            } label: {
                                                VStack(alignment: .leading, spacing: 2) {
                                                    Text(result.title)
                                                        .font(.body)
                                                        .foregroundStyle(.primary)
                                                    if !result.subtitle.isEmpty {
                                                        Text(result.subtitle)
                                                            .font(.caption)
                                                            .foregroundStyle(.secondary)
                                                    }
                                                }
                                                .frame(maxWidth: .infinity, alignment: .leading)
                                                .padding(.vertical, 8)
                                            }
                                            .buttonStyle(.plain)
                                            Divider()
                                        }
                                    }
                                }
                                .frame(maxHeight: 160)
                                .background(Color(.secondarySystemGroupedBackground))
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                            }

                            if addressLatitude != nil, addressLongitude != nil {
                                Text("Location selected")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }

                Section("Role") {
                    Picker("Select Role", selection: $role) {
                        Text("Driver").tag(StaffRole.driver)
                        Text("Maintenance").tag(StaffRole.maintenance)
                    }
                    .pickerStyle(.menu)
                    .onChange(of: role) { _, newRole in
                        if newRole == .driver {
                            addressLatitude = nil
                            addressLongitude = nil
                            showMaintenanceAddressSuggestions = false
                            maintenanceAddressSearch.searchResults = []
                        } else {
                            addressLatitude = nil
                            addressLongitude = nil
                        }
                    }
                }

                Section("Additional Info") {
                    if role == .driver {
                        TextField("License ID", text: $licenseID)
                        Picker("Vehicle Type", selection: $vehicleType) {
                            ForEach(["Car", "Truck", "Mini Truck"], id: \.self) { type in
                                Text(type)
                            }
                        }
                        TextField("Experience (Years)", text: $experienceInYears)
                            .keyboardType(.numberPad)
                        TextField("Distance Traveled", text: $distanceTraveled)
                    } else {
                        TextField("Specialization", text: $specialization)
                    }
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Add Staff")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    if isSaving {
                        ProgressView()
                    } else {
                        Button("Save") { saveStaff() }
                            .disabled(!isFormValid)
                    }
                }
            }
            .alert("Success", isPresented: $showSuccessAlert) {
                Button("OK") {
                    onSave?()
                    dismiss()
                }
            } message: {
                Text("Staff created. Password setup email sent.")
            }
        }
    }

    private func selectMaintenanceAddressSuggestion(_ completion: MKLocalSearchCompletion) {
        maintenanceAddressSearch.resolveLocation(from: completion) { mapItem in
            DispatchQueue.main.async {
                guard let mapItem = mapItem else { return }
                let coord = mapItem.placemark.coordinate
                addressLatitude = coord.latitude
                addressLongitude = coord.longitude
                let sub = completion.subtitle
                isSelectingMaintenanceAddress = true
                address = sub.isEmpty ? completion.title : "\(completion.title), \(sub)"
                showMaintenanceAddressSuggestions = false
                maintenanceAddressSearch.searchResults = []
            }
        }
    }

    private func saveStaff() {
        isSaving = true
        errorMessage = nil

        Auth.auth().createUser(withEmail: normalizedEmail, password: UUID().uuidString) { authResult, error in
            if let error {
                DispatchQueue.main.async {
                    self.errorMessage = error.localizedDescription
                    self.isSaving = false
                }
                return
            }

            guard let uid = authResult?.user.uid else {
                DispatchQueue.main.async {
                    self.errorMessage = "Unable to create account."
                    self.isSaving = false
                }
                return
            }

            Auth.auth().sendPasswordReset(withEmail: normalizedEmail) { _ in
                saveStaffData(userID: uid)
            }
        }
    }

    private func saveStaffData(userID: String) {
        if role == .maintenance {
            let trimmed = address.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else {
                isSaving = false
                errorMessage = "Enter a work address."
                return
            }
            if let lat = addressLatitude, let lng = addressLongitude {
                commitStaffToFirestore(userID: userID, maintenanceLatitude: lat, maintenanceLongitude: lng)
                return
            }
            CLGeocoder().geocodeAddressString(trimmed) { placemarks, _ in
                DispatchQueue.main.async {
                    if let coord = placemarks?.first?.location?.coordinate {
                        self.addressLatitude = coord.latitude
                        self.addressLongitude = coord.longitude
                        self.commitStaffToFirestore(
                            userID: userID,
                            maintenanceLatitude: coord.latitude,
                            maintenanceLongitude: coord.longitude
                        )
                    } else {
                        self.isSaving = false
                        self.errorMessage = "Could not locate that address on the map. Pick a suggestion from the list or refine the address."
                    }
                }
            }
            return
        }

        commitStaffToFirestore(userID: userID, maintenanceLatitude: nil, maintenanceLongitude: nil)
    }

    private func commitStaffToFirestore(userID: String, maintenanceLatitude: Double?, maintenanceLongitude: Double?) {
        let db = Firestore.firestore()
        let createdAt = Timestamp()
        let roleValue = role.rawValue

        let userData: [String: Any] = [
            "uid": userID,
            "name": name,
            "email": normalizedEmail,
            "role": roleValue,
            "createdAt": createdAt
        ]

        let batch = db.batch()
        let userRef = db.collection("users").document(userID)
        batch.setData(userData, forDocument: userRef, merge: true)

        if role == .driver {
            let driverData: [String: Any] = [
                "id": userID,
                "uid": userID,
                "userId": userID,
                "name": name,
                "email": normalizedEmail,
                "role": "driver",
                "age": "",
                "address": address,
                "mobileNumber": phone,
                "licenseID": licenseID,
                "vehicleType": [vehicleType],
                "totalTrips": 0,
                "experienceInYears": Int(experienceInYears) ?? 0,
                "distanceTraveled": distanceTraveled,
                "driverStatus": "available",
                "createdAt": createdAt
            ]
            let driverRef = db.collection("drivers").document(userID)
            batch.setData(driverData, forDocument: driverRef, merge: true)
        } else {
            var maintenanceData: [String: Any] = [
                "id": userID,
                "uid": userID,
                "userId": userID,
                "name": name,
                "email": normalizedEmail,
                "role": "maintenance",
                "mobileNumber": phone,
                "address": address,
                "specialization": specialization,
                "status": "available",
                "assignedRequests": 0,
                "createdAt": createdAt
            ]
            if let lat = maintenanceLatitude, let lng = maintenanceLongitude {
                maintenanceData["addressLatitude"] = lat
                maintenanceData["addressLongitude"] = lng
            }
            let maintenanceRef = db.collection("maintenance").document(userID)
            batch.setData(maintenanceData, forDocument: maintenanceRef, merge: true)
        }

        batch.commit { error in
            DispatchQueue.main.async {
                self.isSaving = false
                if let error {
                    self.errorMessage = "Failed to save staff: \(error.localizedDescription)"
                } else {
                    self.driverViewModel.fetchDrivers()
                    self.showSuccessAlert = true
                }
            }
        }
    }
}

enum StaffRole: String, CaseIterable {
    case driver
    case maintenance
}


    


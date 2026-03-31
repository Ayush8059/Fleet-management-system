import SwiftUI
import PhotosUI
import UIKit

// MARK: - Theme

private let dkBg = Color(red: 0.11, green: 0.11, blue: 0.12)
private let dkCard = Color(red: 0.16, green: 0.16, blue: 0.18)
private let dkBorder = Color.white.opacity(0.1)
private let dkText = Color.white
private let dkSecondary = Color.white.opacity(0.6)
private let dkAccent = Color(red: 0.10, green: 0.65, blue: 0.85)

private let ltBg = Color(uiColor: .systemGroupedBackground)
private let ltCard = Color.white
private let ltBorder = Color.black.opacity(0.08)
private let ltText = Color.black
private let ltSecondary = Color.black.opacity(0.6)

// MARK: - Main View

struct DriverMaintenanceView: View {
    @ObservedObject var tripViewModel: TripViewModel
    @State private var showRequestModal = false
    @State private var maintenanceItems: [MaintenanceRequestModel] = []
    @State private var hasLoaded = false
    @StateObject private var driverViewModel = DriverViewModel()
    
    @Environment(\.colorScheme) var scheme
    
    private var bg: Color { scheme == .dark ? dkBg : ltBg }
    private var card: Color { scheme == .dark ? dkCard : ltCard }
    private var border: Color { scheme == .dark ? dkBorder : ltBorder }
    private var text: Color { scheme == .dark ? dkText : ltText }
    private var secondary: Color { scheme == .dark ? dkSecondary : ltSecondary }
    private var accent: Color { dkAccent }
    
    private var currentTrip: Trip? {
        tripViewModel.activeTrips.first
    }
    
    private var activeRequests: [MaintenanceRequestModel] {
        maintenanceItems.filter { $0.status != "Completed" }
    }
    
    private var resolvedRequests: [MaintenanceRequestModel] {
        maintenanceItems.filter { $0.status == "Completed" }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                bg.ignoresSafeArea()
                
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        
                        // MARK: Header
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Maintenance")
                                    .font(.largeTitle.weight(.bold))
                                    .foregroundColor(text)
                                Text("Manage your vehicle requests")
                                    .font(.subheadline)
                                    .foregroundColor(secondary)
                            }
                            
                            Spacer()
                            
                            Button {
                                showRequestModal = true
                            } label: {
                                Image(systemName: "plus")
                                    .font(.system(size: 20, weight: .semibold))
                                    .foregroundColor(.white)
                                    .frame(width: 48, height: 48)
                                    .background(
                                        Circle()
                                            .fill(accent)
                                            .shadow(color: accent.opacity(0.3), radius: 8, x: 0, y: 4)
                                    )
                            }
                        }
                        .padding(.top, 20)
                        
                        // MARK: Empty State
                        if maintenanceItems.isEmpty {
                            VStack(spacing: 16) {
                                Image(systemName: "wrench.and.screwdriver")
                                    .font(.system(size: 50))
                                    .foregroundColor(secondary)
                                
                                Text("No maintenance requests")
                                    .foregroundColor(secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.top, 60)
                        }
                        
                        // MARK: Active Requests
                        if !activeRequests.isEmpty {
                            Text("Active Requests".uppercased())
                                .font(.caption.weight(.bold))
                                .foregroundColor(secondary)
                                .padding(.top, 16)
                                .padding(.leading, 4)
                                
                            ForEach(activeRequests) { item in
                                MaintenanceCard(item: item) {
                                    withAnimation {
                                        maintenanceItems.removeAll { $0.id == item.id }
                                        deleteData(item: item)
                                    }
                                }
                            }
                        }
                        
                        // MARK: Resolved Requests
                        if !resolvedRequests.isEmpty {
                            Text("Resolved Requests".uppercased())
                                .font(.caption.weight(.bold))
                                .foregroundColor(secondary)
                                .padding(.top, 20)
                                .padding(.leading, 4)
                                
                            ForEach(resolvedRequests) { item in
                                MaintenanceCard(item: item) {
                                    withAnimation {
                                        maintenanceItems.removeAll { $0.id == item.id }
                                        deleteData(item: item)
                                    }
                                }
                                .opacity(0.7)
                            }
                        }
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 120)
                }
            }
            .onAppear {
                driverViewModel.loadCurrentDriver()
                tripViewModel.fetchTrips()
                if !hasLoaded {
                    loadData()
                    hasLoaded = true
                }
            }
            .sheet(isPresented: $showRequestModal) {
                MaintenanceRequestModal(currentTrip: currentTrip) { issue, type, plate, priority, imageData in
                    let newItem = MaintenanceRequestModel(
                        id: UUID().uuidString,
                        vehicleID: plate,
                        vehicleName: type,
                        dueDate: Date().addingTimeInterval(7 * 24 * 60 * 60),
                        status: "Pending",
                        serviceType: "Regular",
                        issueDescription: issue,
                        maintenanceType: "Unscheduled",
                        priority: priority.rawValue,
                        reportedBy: driverViewModel.driver?.name ?? "Unknown Driver",
                        reportedById: driverViewModel.driver?.id ?? "unknown_id",
                        reportedAt: Date(),
                        partsAvailabilityConfirmed: false,
                        causeIdentified: false,
                        imageData: imageData
                    )
                    
                    withAnimation {
                        maintenanceItems.insert(newItem, at: 0)
                        saveData(newItem)
                    }
                }
            }
        }
    }
    
    // MARK: - Persistence
    
    func saveData(_ item: MaintenanceRequestModel) {
        FirestoreService.shared.submitMaintenanceRequest(item) { success in
            if success {
                // print("✅ Maintenance request saved to Firestore")
                // Notify the Fleet Manager about the breakdown report
                NotificationViewModel.sendNotification(
                    type: .vehicleBreakdownReport,
                    title: "Vehicle Breakdown Report",
                    message: "\(item.reportedBy) reported an issue with \(item.vehicleName): \(item.issueDescription)",
                    recipientRole: "fleetmanager",
                    relatedID: item.id
                )
            } else {
                // print("❌ Failed to save maintenance request")
            }
        }
    }
    
    func deleteData(item: MaintenanceRequestModel) {
        FirestoreService.shared.deleteMaintenanceRequest(requestID: item.id) { success in
            if success {
                // print("✅ Maintenance request deleted from Firestore")
            }
        }
    }
    
    func loadData() {
        FirestoreService.shared.fetchMaintenanceRequests { requests in
            self.maintenanceItems = requests.sorted(by: { $0.reportedAt > $1.reportedAt })
        }
    }
}

// MARK: - Maintenance Card

struct MaintenanceCard: View {
    let item: MaintenanceRequestModel
    var onCancel: () -> Void
    
    @State private var showCancelAlert = false
    @Environment(\.colorScheme) var scheme
    
    private var card: Color { scheme == .dark ? dkCard : ltCard }
    private var border: Color { scheme == .dark ? dkBorder : ltBorder }
    private var text: Color { scheme == .dark ? dkText : ltText }
    private var secondary: Color { scheme == .dark ? dkSecondary : ltSecondary }
    private var accent: Color { dkAccent }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            
            // MARK: Top Row: Vehicle & Icon
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.vehicleName)
                        .font(.headline)
                        .foregroundColor(text)
                    
                    Text(item.vehicleID.prefix(10).uppercased())
                        .font(.caption.monospaced().weight(.semibold))
                        .foregroundColor(accent)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(accent.opacity(0.1))
                        .clipShape(Capsule())
                }
                
                Spacer()
                
                Image(systemName: "wrench.and.screwdriver.fill")
                    .foregroundColor(accent)
                    .padding(10)
                    .background(accent.opacity(0.1))
                    .clipShape(Circle())
            }
            
            Divider()
                .background(border)
            
            // MARK: Middle Row: Description
            Text(item.issueDescription)
                .font(.subheadline)
                .foregroundColor(secondary)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
            
            // MARK: Bottom Row: Status & Actions
            HStack {
                HStack(spacing: 6) {
                    Circle()
                        .fill(item.status == "Pending" ? Color.orange : Color.green)
                        .frame(width: 6, height: 6)
                    Text(item.status.capitalized)
                        .font(.caption.weight(.semibold))
                        .foregroundColor(text)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(text.opacity(0.05))
                .clipShape(Capsule())
                
                Spacer()
                
                if item.status == "Pending" {
                    Button {
                        showCancelAlert = true
                    } label: {
                        Text("Cancel")
                            .font(.caption.weight(.bold))
                            .foregroundColor(.red)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.red.opacity(0.1))
                            .clipShape(Capsule())
                    }
                } else {
                    Text(item.priority.uppercased())
                        .font(.caption2.weight(.bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(secondary)
                        .clipShape(Capsule())
                }
            }
        }
        .padding(18)
        .background(card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(border, lineWidth: 1))
        .shadow(color: .black.opacity(0.04), radius: 8, x: 0, y: 4)
        .alert("Cancel Request?", isPresented: $showCancelAlert) {
            Button("Yes", role: .destructive) { onCancel() }
            Button("No", role: .cancel) {}
        }
    }
}

// MARK: - Native Form Modal

struct MaintenanceRequestModal: View {
    let currentTrip: Trip?
    var onSubmit: (String, String, String, RequestPriority, Data?) -> Void
    @Environment(\.dismiss) var dismiss
    
    @State private var vehicleType = ""
    @State private var numberPlate = ""
    @State private var description = ""
    @State private var priority: RequestPriority = .medium
    
    @State private var showPhotoOptions = false
    @State private var showCamera = false
    @State private var showPhotoPicker = false
    
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var selectedImage: UIImage?
    
    init(currentTrip: Trip?, onSubmit: @escaping (String, String, String, RequestPriority, Data?) -> Void) {
        self.currentTrip = currentTrip
        self.onSubmit = onSubmit
        
        _vehicleType = State(initialValue: currentTrip?.vehicleType.rawValue ?? "")
        _numberPlate = State(initialValue: currentTrip?.vehicleID ?? "")
    }
    
    var isFormValid: Bool {
        !vehicleType.isEmpty && !numberPlate.isEmpty && !description.isEmpty
    }
    
    var body: some View {
        NavigationStack {
            Form {
                // MARK: Vehicle Details
                Section {
                    TextField("Vehicle Type (e.g., Truck)", text: $vehicleType)
                    TextField("Number Plate", text: $numberPlate)
                        .textInputAutocapitalization(.characters)
                } header: {
                    Text("Vehicle Details")
                }
                
                // MARK: Priority
                Section {
                    Picker("Priority", selection: $priority) {
                        ForEach(RequestPriority.allCases, id: \.self) { p in
                            Text(p.rawValue.capitalized).tag(p)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.vertical, 4)
                } header: {
                    Text("Priority Level")
                }
                
                // MARK: Issue Description
                Section {
                    ZStack(alignment: .topLeading) {
                        if description.isEmpty {
                            Text("Briefly describe the vehicle issue...")
                                .foregroundColor(Color(uiColor: .placeholderText))
                                .padding(.top, 8)
                                .padding(.leading, 4)
                        }
                        
                        TextEditor(text: $description)
                            .frame(minHeight: 100)
                            .padding(.horizontal, -4)
                    }
                } header: {
                    Text("Issue Description")
                }
                
                // MARK: Evidence
                Section {
                    Button {
                        showPhotoOptions = true
                    } label: {
                        if let selectedImage {
                            Image(uiImage: selectedImage)
                                .resizable()
                                .scaledToFill()
                                .frame(height: 180)
                                .frame(maxWidth: .infinity)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .padding(.vertical, 8)
                        } else {
                            HStack(spacing: 12) {
                                Image(systemName: "camera.fill")
                                    .font(.title3)
                                Text("Upload Photo Evidence")
                                    .font(.body)
                                Spacer()
                            }
                            .foregroundColor(.blue)
                            .padding(.vertical, 8)
                        }
                    }
                } header: {
                    Text("Evidence (Optional)")
                } footer: {
                    Text("Photos help mechanics identify the parts needed faster.")
                }
            }
            .navigationTitle("New Request")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Submit") {
                        if isFormValid {
                            onSubmit(
                                description,
                                vehicleType,
                                numberPlate,
                                priority,
                                selectedImage?.jpegData(compressionQuality: 0.8)
                            )
                            dismiss()
                        }
                    }
                    .font(.headline)
                    .disabled(!isFormValid)
                }
            }
            .confirmationDialog("Add Photo", isPresented: $showPhotoOptions) {
                Button("Take Photo") { showCamera = true }
                Button("Choose from Library") { showPhotoPicker = true }
                Button("Cancel", role: .cancel) {}
            }
            .photosPicker(isPresented: $showPhotoPicker, selection: $selectedPhotoItem, matching: .images)
            .sheet(isPresented: $showCamera) {
                CameraPicker(selectedImage: $selectedImage)
            }
            .onChange(of: selectedPhotoItem) { _, newItem in
                Task {
                    if let data = try? await newItem?.loadTransferable(type: Data.self),
                       let uiImage = UIImage(data: data) {
                        selectedImage = uiImage
                    }
                }
            }
        }
    }
}

// MARK: - Camera Picker

struct CameraPicker: UIViewControllerRepresentable {
    @Binding var selectedImage: UIImage?
    @Environment(\.dismiss) var dismiss
    
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = UIImagePickerController.isSourceTypeAvailable(.camera) ? .camera : .photoLibrary
        picker.delegate = context.coordinator
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: CameraPicker
        
        init(_ parent: CameraPicker) {
            self.parent = parent
        }
        
        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let image = info[.originalImage] as? UIImage {
                parent.selectedImage = image
            }
            parent.dismiss()
        }
        
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

#Preview("Driver Maintenance") {
    // Provide a TripViewModel for preview purposes
    let tripVM = TripViewModel()
    return DriverMaintenanceView(tripViewModel: tripVM)
}

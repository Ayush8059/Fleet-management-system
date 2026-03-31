import SwiftUI

struct InspectionScreen: View {
    let order: WorkOrder
    @Environment(\.dismiss) var dismiss

    @State private var beforeImage: UIImage? = nil
    @State private var afterImage: UIImage? = nil
    
    @State private var repairNotes: String = ""
    @State private var causeIdentified  = false
    @State private var partsChecked     = false
    
    @State private var showingImagePicker = false
    @State private var showingPickerSheet = false
    @State private var imageSourceType: UIImagePickerController.SourceType = .camera
    @State private var imageToUpdate: ImageUpdateType? = nil
    
    enum ImageUpdateType: Identifiable {
        case before, after
        var id: Self { self }
    }
    
    // Logic: Initialized based on the order's current status
    @State private var repairStarted: Bool

    init(order: WorkOrder) {
        self.order = order
        // Check if the status is already "In Progress" or "Completed"
        let isStarted = (order.status == .inProgress || order.status == .completed || order.status == .inspection)
        _repairStarted = State(initialValue: isStarted)
    }

    private var readyToStart: Bool { beforeImage != nil && causeIdentified && partsChecked }
    private var readyToComplete: Bool { readyToStart && repairStarted && afterImage != nil }

    @State private var completedOrder: WorkOrder? = nil

    var body: some View {
        NavigationStack {
            ZStack {
                MaintenanceTheme.background.ignoresSafeArea()
                
                if let finished = completedOrder {
                    // Show report immediately after completion
                    MaintenanceReportView(order: finished)
                        .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .opacity))
                } else {
                    ScrollView {
                        VStack(spacing: 20) {

                            // ── Vehicle Header Card ───────────────────────────
                            MaintenanceGlassCard {
                                HStack(spacing: 14) {
                                    IconBadge(systemName: "car.fill",
                                              color: MaintenanceTheme.tealAccent, size: 46)

                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(order.vehicleName)
                                            .font(.title2.weight(.bold))
                                        Text(order.issueSummary)
                                            .font(.subheadline)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(2)
                                    }
                                    Spacer()
                                    MaintenanceStatusBadge(status: order.priority.rawValue.uppercased(), color: order.priority.color)
                                }
                            }
                            .padding(.horizontal, 16)

                            // ── Progress Tracker ──
                            WorkflowProgressBar(repairStarted: repairStarted, readyToComplete: readyToComplete)
                                .padding(.horizontal, 16)

                            // ── Step 1: Before Photo ──
                            WorkflowStepCard(
                                stepNumber: "1",
                                title: "Upload Before Photo",
                                icon: "camera.fill",
                                isCompleted: beforeImage != nil,
                                actionText: beforeImage != nil ? "Photo Captured ✓" : "Take Photo",
                                capturedImage: beforeImage,
                                onAction: { 
                                    imageToUpdate = .before 
                                    showingImagePicker = true
                                }
                            )
                            .padding(.horizontal, 16)

                            // ── Step 2: Diagnostics ──
                            MaintenanceGlassCard {
                                VStack(alignment: .leading, spacing: 14) {
                                    HStack(spacing: 10) {
                                        StepCircle(number: "2", isCompleted: causeIdentified && partsChecked)
                                        Text("Diagnostics").font(.headline)
                                        Spacer()
                                        if causeIdentified && partsChecked { Image(systemName: "checkmark.circle.fill").foregroundStyle(MaintenanceTheme.priorityLow) }
                                    }
                                    ToggleRow(label: "Cause Identified", icon: "magnifyingglass", isOn: $causeIdentified)
                                    Divider()
                                    ToggleRow(label: "Parts Availability Confirmed", icon: "shippingbox.fill", isOn: $partsChecked)
                                }
                            }
                            .padding(.horizontal, 16)

                            // ── Step 3: Repair Notes ──
                            MaintenanceGlassCard {
                                VStack(alignment: .leading, spacing: 10) {
                                    HStack(spacing: 10) {
                                        StepCircle(number: "3", isCompleted: !repairNotes.isEmpty)
                                        Text("Repair Notes").font(.headline)
                                    }
                                    TextEditor(text: $repairNotes)
                                        .frame(minHeight: 80)
                                        .padding(10)
                                        .background(MaintenanceTheme.background, in: RoundedRectangle(cornerRadius: 10))
                                }
                            }
                            .padding(.horizontal, 16)

                            // ── Start Repair Button (Updates status to In Progress) ──
                            if !repairStarted {
                                ActionButton(
                                    title: "Start Repair",
                                    icon: "wrench.fill",
                                    color: MaintenanceTheme.tealAccent,
                                    isEnabled: readyToStart
                                ) {
                                    withAnimation(.spring(response: 0.4)) { repairStarted = true }
                                    FirestoreService.shared.updateWorkOrderStatus(orderID: order.id, newStatus: .inProgress) { _ in }
                                }
                                .padding(.horizontal, 16)
                            }

                            // ── Post-repair steps ──
                            if repairStarted {
                                WorkflowStepCard(
                                    stepNumber: "4",
                                    title: "Upload After Photo",
                                    icon: "camera.fill",
                                    isCompleted: afterImage != nil,
                                    actionText: afterImage != nil ? "Photo Captured ✓" : "Take Photo",
                                    capturedImage: afterImage,
                                    onAction: { 
                                        imageToUpdate = .after
                                        showingImagePicker = true
                                    }
                                )
                                .padding(.horizontal, 16)
                                .transition(.move(edge: .bottom).combined(with: .opacity))

                                ActionButton(title: "Mark Complete", icon: "checkmark.seal.fill", color: MaintenanceTheme.statusCompleted, isEnabled: readyToComplete) {
                                    FirestoreService.shared.completeWorkOrder(
                                        orderID: order.id,
                                        notes: repairNotes,
                                        causeIdentified: causeIdentified,
                                        partsChecked: partsChecked
                                    ) { success in
                                        if success {
                                            // Notify the Fleet Manager
                                            NotificationViewModel.sendNotification(
                                                type: .maintenanceCompleted,
                                                title: "Maintenance Completed",
                                                message: "Work order for \(order.vehicleName) has been completed.",
                                                recipientRole: "fleetmanager",
                                                relatedID: order.id
                                            )
                                            
                                            // Update local state to show report immediately
                                            var updated = order
                                            updated.status = .completed
                                            updated.repairNotes = repairNotes
                                            updated.causeIdentified = causeIdentified
                                            updated.partsChecked = partsChecked
                                            updated.completedAt = Date()
                                            updated.beforeImage = beforeImage
                                            updated.afterImage = afterImage
                                            
                                            withAnimation(.easeInOut(duration: 0.4)) {
                                                completedOrder = updated
                                            }
                                        }
                                    }
                                }
                                .padding(.horizontal, 16)
                                .transition(.move(edge: .bottom).combined(with: .opacity))
                            }
                        }
                        .padding(.top, 16)
                        .padding(.bottom, 40)
                    }
                }
            }
            .navigationTitle(completedOrder == nil ? "Inspection" : "")
            .navigationBarTitleDisplayMode(.inline)
            .confirmationDialog("Select Photo Source", isPresented: $showingImagePicker, titleVisibility: .visible) {
                Button("Camera") {
                    imageSourceType = .camera
                    // Trigger picker sheet
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                        showingPickerSheet = true
                    }
                }
                Button("Photo Library") {
                    imageSourceType = .photoLibrary
                    // Trigger picker sheet
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                        showingPickerSheet = true
                    }
                }
                Button("Cancel", role: .cancel) { imageToUpdate = nil }
            }
            .sheet(isPresented: $showingPickerSheet) {
                MaintenanceImagePicker(image: Binding(
                    get: { imageToUpdate == .before ? beforeImage : afterImage },
                    set: { newImage in
                        if imageToUpdate == .before { beforeImage = newImage }
                        else { afterImage = newImage }
                    }
                ), sourceType: imageSourceType)
            }
        }
    }
}


// MARK: - MISSING SUBVIEWS (Added here to fix Scope Errors)

private struct WorkflowProgressBar: View {
    let repairStarted: Bool
    let readyToComplete: Bool
    private var step: Int { readyToComplete ? 3 : (repairStarted ? 2 : 1) }
    private let labels = ["Diagnose", "Repair", "Complete"]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<labels.count, id: \.self) { i in
                HStack(spacing: 0) {
                    ZStack {
                        Circle()
                            .fill(i < step ? MaintenanceTheme.tealAccent : Color(.systemGray4))
                            .frame(width: 26, height: 26)
                        if i < step {
                            Image(systemName: "checkmark").font(.system(size: 11, weight: .bold)).foregroundStyle(.white)
                        } else {
                            Text("\(i + 1)").font(.system(size: 11, weight: .bold)).foregroundStyle(i == step ? .white : .secondary)
                        }
                    }
                    if i < labels.count - 1 {
                        Rectangle().fill(i < step - 1 ? MaintenanceTheme.tealAccent : Color(.systemGray4)).frame(height: 2)
                    }
                }.frame(maxWidth: i < labels.count - 1 ? .infinity : nil)
            }
        }
        .padding(10).background(MaintenanceTheme.cardBackground, in: RoundedRectangle(cornerRadius: 14)).shadow(radius: 2)
    }
}

private struct WorkflowStepCard: View {
    let stepNumber: String
    let title: String
    let icon: String
    let isCompleted: Bool
    let actionText: String
    let capturedImage: UIImage?
    let onAction: () -> Void

    var body: some View {
        MaintenanceGlassCard {
            VStack(spacing: 14) {
                HStack {
                    StepCircle(number: stepNumber, isCompleted: isCompleted)
                    Text(title).font(.headline)
                    Spacer()
                    if isCompleted { Image(systemName: "checkmark.circle.fill").foregroundStyle(MaintenanceTheme.priorityLow) }
                }
                
                if let uiImage = capturedImage {
                    Image(uiImage: uiImage)
                        .resizable()
                        .aspectRatio(4/3, contentMode: .fill)
                        .frame(maxWidth: .infinity)
                        .frame(height: 200)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .clipped()
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.white.opacity(0.1), lineWidth: 1))
                }
                
                Button(action: onAction) {
                    Label(actionText, systemImage: isCompleted ? "checkmark" : icon)
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                        .background((isCompleted ? MaintenanceTheme.priorityLow : MaintenanceTheme.tealAccent).opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
                }.buttonStyle(.plain)
            }
        }
    }
}

private struct ToggleRow: View {
    let label: String
    let icon: String
    @Binding var isOn: Bool
    var body: some View {
        Toggle(isOn: $isOn) { Label(label, systemImage: icon).font(.subheadline) }.tint(MaintenanceTheme.tealAccent)
    }
}

private struct ActionButton: View {
    let title: String
    let icon: String
    let color: Color
    let isEnabled: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Label(title, systemImage: icon).font(.headline).foregroundStyle(.white)
                .frame(maxWidth: .infinity).padding(.vertical, 16)
                .background(isEnabled ? color : Color(.systemGray3), in: RoundedRectangle(cornerRadius: 14))
        }.disabled(!isEnabled).buttonStyle(.plain)
    }
}

#Preview {
    Text("Preview Disabled")
}

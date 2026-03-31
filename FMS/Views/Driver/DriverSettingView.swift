import SwiftUI

struct DriverSettingView: View {
    @State private var isAvailable: Bool = true
    @State private var showingAlert: Bool = false
    @State private var pendingAvailabilityChange: Bool?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) var scheme

    @ObservedObject var viewModel: DriverViewModel
    @State private var driverName: String

    // MARK: - Theme (Same as Dashboard & Maintenance)
    // MARK: - Theme (ADD THIS AT TOP OF FILE)

    private let dkBg = Color(red: 0.07, green: 0.07, blue: 0.09)
    private let dkCard = Color(red: 0.13, green: 0.13, blue: 0.16)
    private let dkBorder = Color.white.opacity(0.06)
    private let dkText = Color.white
    private let dkSecondary = Color.white.opacity(0.5)
    private let dkAccent = Color(red: 0.10, green: 0.65, blue: 0.85)

    private let ltBg = Color.white
    private let ltCard = Color(uiColor: .systemGray6)
    private let ltBorder = Color.black.opacity(0.06)
    private let ltText = Color.black
    private let ltSecondary = Color.black.opacity(0.5)
    private var bg: Color { scheme == .dark ? dkBg : ltBg }
    private var card: Color { scheme == .dark ? dkCard : ltCard }
    private var border: Color { scheme == .dark ? dkBorder : ltBorder }
    private var text: Color { scheme == .dark ? dkText : ltText }
    private var secondary: Color { scheme == .dark ? dkSecondary : ltSecondary }
    private var accent: Color { dkAccent }

    init(viewModel: DriverViewModel, driverName: String) {
        self.viewModel = viewModel
        _driverName = State(initialValue: driverName)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                bg.ignoresSafeArea()

                VStack(spacing: 20) {

                    // MARK: - Header
                    HStack {
                        Button {
                            dismiss()
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "xmark")
                                Text("Close")
                            }
                            .font(.subheadline.bold())
                            .padding(.vertical, 8)
                            .padding(.horizontal, 14)
                            .background(card)
                            .foregroundColor(text)
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(border))
                        }

                        Spacer()
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    .padding(.bottom, 4)

                    // MARK: - Personal Details
                    settingsSection(title: "Personal Details") {
                        HStack {
                            Image(systemName: "person.fill").foregroundColor(accent)
                            Text(driverName.isEmpty ? (viewModel.driver?.name ?? "Driver") : driverName)
                                .foregroundColor(text).bold()
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundColor(secondary)
                        }
                    }

                    // MARK: - Availability
                    settingsSection(title: "Availability") {
                        HStack {
                            Image(systemName: "person.fill").foregroundColor(accent)
                            Text("Available for Trips")
                                .foregroundColor(text)
                            Spacer()
                            Toggle("", isOn: $isAvailable)
                                .labelsHidden()
                                .tint(accent)
                                .onChange(of: isAvailable) { _, newValue in
                                    pendingAvailabilityChange = newValue
                                    showingAlert = true
                                }
                        }
                    }

                    Spacer()

                    // MARK: - Logout
                    Button(action: { resetAppToRoot() }) {
                        Text("Logout")
                            .foregroundColor(.red)
                            .fontWeight(.bold)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(card)
                            .cornerRadius(14)
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(border)
                            )
                    }
                    .padding(.horizontal, 20)
                }
            }
            .navigationBarHidden(true)
            .onAppear {
                if driverName.isEmpty {
                    viewModel.loadCurrentDriver()
                    driverName = viewModel.driver?.name ?? "Driver"
                }
                if let driverStatus = viewModel.driver?.driverStatus {
                    isAvailable = driverStatus == .available
                }
            }
            .alert("Change Availability?", isPresented: $showingAlert) {
                Button("Cancel", role: .cancel) {
                    if let pendingChange = pendingAvailabilityChange {
                        isAvailable = !pendingChange
                    }
                }
                Button("Confirm") {
                    if let pendingChange = pendingAvailabilityChange {
                        updateAvailability(pendingChange)
                    }
                }
            } message: {
                Text("Are you sure you want to change your availability?")
            }
        }
    }

    // MARK: - Section Builder

    private func settingsSection<Content: View>(
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
                .foregroundColor(secondary)

            content()
                .padding()
                .background(card)
                .cornerRadius(14)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(border)
                )
        }
        .padding(.horizontal, 20)
    }

    // MARK: - Logic

    @EnvironmentObject var authVM: AuthViewModel

    func resetAppToRoot() {
        authVM.logout()
    }

    func updateAvailability(_ isAvailable: Bool) {
        viewModel.updateAvailability(isAvailable: isAvailable)
    }
}

// MARK: - Preview

#Preview {
    DriverSettingView(viewModel: DriverViewModel(), driverName: "Driver")
}

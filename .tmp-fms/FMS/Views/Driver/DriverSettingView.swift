import SwiftUI

struct DriverSettingView: View {
    @State private var isAvailable: Bool = true
    @State private var showingAlert: Bool = false
    @State private var pendingAvailabilityChange: Bool?
    @State private var totalDistanceTraveled: Double = 0.0

    @Environment(\.dismiss) private var dismiss
    @ObservedObject var viewModel: DriverViewModel
    @State private var driverName: String

    private let dkBg = Color(red: 0.07, green: 0.07, blue: 0.09)
    private let dkCard = Color(red: 0.13, green: 0.13, blue: 0.16)
    private let dkBorder = Color.white.opacity(0.06)

    init(viewModel: DriverViewModel, driverName: String) {
        self.viewModel = viewModel
        _driverName = State(initialValue: driverName)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {

                // MARK: - Personal Details
                settingsSection(title: "Personal Details") {
                    HStack {
                        Image(systemName: "person.fill").foregroundColor(.cyan)
                        Text(driverName.isEmpty ? (viewModel.driver?.name ?? "Driver") : driverName)
                            .foregroundColor(.white).bold()
                        Spacer()
                        Image(systemName: "chevron.right").foregroundColor(.white.opacity(0.3))
                    }
                }

                // MARK: - Availability
                settingsSection(title: "Availability") {
                    HStack {
                        Image(systemName: "person.fill").foregroundColor(.cyan)
                        Text("Available for Trips").foregroundColor(.white)
                        Spacer()
                        Toggle("", isOn: $isAvailable)
                            .labelsHidden()
                            .tint(.cyan)
                            .onChange(of: isAvailable) { newValue in
                                pendingAvailabilityChange = newValue
                                showingAlert = true
                            }
                    }
                }

                // MARK: - Earnings
                settingsSection(title: "Earnings") {
                    HStack {
                        Image(systemName: "wallet.pass.fill").foregroundColor(.cyan)
                        Text("Earnings").foregroundColor(.white)
                        Spacer()
                        Text("$ \(totalDistanceTraveled, specifier: "%.2f")")
                            .fontWeight(.bold)
                            .foregroundColor(.cyan)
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
                        .background(dkCard)
                        .cornerRadius(14)
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(dkBorder, lineWidth: 1))
                }
                .padding(.horizontal, 20)
            }
            .padding()
            .background(dkBg.ignoresSafeArea())
            .navigationTitle("Settings")
            .toolbarColorScheme(.dark, for: .navigationBar)
            .onAppear {
                if driverName.isEmpty {
                    viewModel.loadCurrentDriver()
                    driverName = viewModel.driver?.name ?? "Driver"
                }
                if let driverStatus = viewModel.driver?.driverStatus {
                    isAvailable = driverStatus == .available
                }
                fetchTotalDistanceTraveled()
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
    private func settingsSection<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
                .foregroundColor(.white.opacity(0.5))

            content()
                .padding()
                .background(dkCard)
                .cornerRadius(14)
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(dkBorder, lineWidth: 1))
        }
        .padding(.horizontal, 20)
    }

    @EnvironmentObject var authVM: AuthViewModel

    func resetAppToRoot() {
        authVM.logout()
    }

    func updateAvailability(_ isAvailable: Bool) {
        viewModel.updateAvailability(isAvailable: isAvailable)
    }

    func fetchTotalDistanceTraveled() {
        FirestoreService.shared.fetchCompletedTrips { trips in
            DispatchQueue.main.async {
                self.totalDistanceTraveled = trips.reduce(0) { total, trip in
                    if let distance = Double(trip.distance) {
                        return total + distance
                    } else { return total }
                }
            }
        }
    }
}

#Preview {
    DriverSettingView(viewModel: DriverViewModel(), driverName: "Driver")
        .preferredColorScheme(.dark)
}

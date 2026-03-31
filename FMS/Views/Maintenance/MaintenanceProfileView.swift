import SwiftUI
import FirebaseAuth
import FirebaseFirestore

struct MaintenanceProfileView: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject var authVM: AuthViewModel
    
    @State private var joinedDate: String = "—"
    @State private var profileName: String = "Loading..."
    
    // Persisted preferences
    @AppStorage("selectedTheme") private var selectedTheme = "System"
    @AppStorage("maintenanceNotifications") private var maintenanceNotifications = true
    
    var body: some View {
        ZStack {
            MaintenanceTheme.background.ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 24) {
                    
                    // ── Header Card ─────────────────────────────────────
                    MaintenanceGlassCard {
                        HStack(spacing: 16) {
                            ZStack {
                                Circle()
                                    .fill(MaintenanceTheme.tealAccent.opacity(0.12))
                                    .frame(width: 70, height: 70)
                                
                                Image(systemName: "person.crop.circle.fill")
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 60, height: 60)
                                    .foregroundStyle(MaintenanceTheme.tealAccent)
                            }
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text(profileName)
                                    .font(.system(size: 20, weight: .bold))
                                    .foregroundStyle(MaintenanceTheme.textPrimary)
                                
                                Text(Auth.auth().currentUser?.email ?? "maintenance@fms.com")
                                    .font(.system(size: 14))
                                    .foregroundStyle(MaintenanceTheme.textSecondary)
                            }
                            
                            Spacer()
                        }
                    }
                    .padding(.top, 16)
                    
                    // ── Account Info Section ─────────────────────────────
                    VStack(alignment: .leading, spacing: 12) {
                        MaintenanceSectionHeader(title: "Account Info")
                        
                        MaintenanceGlassCard {
                            VStack(spacing: 0) {
                                ProfileRow(label: "Role", value: "Maintenance Staff")
                                Divider().background(MaintenanceTheme.border).padding(.vertical, 12)
                                ProfileRow(label: "Joined", value: joinedDate)
                            }
                        }
                    }
                    
                    // ── Account Section ──────────────────────────────────
                    VStack(alignment: .leading, spacing: 12) {
                        MaintenanceSectionHeader(title: "Account")
                        
                        MaintenanceGlassCard {
                            NavigationLink {
                                EditProfileView()
                            } label: {
                                ProfileActionRow(label: "Edit Profile")
                            }
                        }
                    }
                    
                    // ── Security Section ─────────────────────────────────
                    VStack(alignment: .leading, spacing: 12) {
                        MaintenanceSectionHeader(title: "Security")
                        
                        MaintenanceGlassCard {
                            NavigationLink {
                                ChangePasswordView()
                            } label: {
                                ProfileActionRow(label: "Change Password")
                            }
                        }
                    }
                    
                    // ── App Settings Section ─────────────────────────────
                    VStack(alignment: .leading, spacing: 12) {
                        MaintenanceSectionHeader(title: "App Settings")
                        
                        MaintenanceGlassCard {
                            ThemePicker(selectedTheme: $selectedTheme)
                        }
                        
                        MaintenanceGlassCard {
                            Button(role: .destructive) {
                                authVM.logout()
                            } label: {
                                Text("Log Out")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(.red)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                    }
                    
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 32)
            }
        }
        .navigationTitle("Profile")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            fetchJoinedDate()
            fetchProfileName()
        }
    }
    
    // MARK: - API / Firestore Helpers
    
    private func fetchJoinedDate() {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        Firestore.firestore().collection("users").document(uid).getDocument { snapshot, _ in
            guard let data = snapshot?.data(), let timestamp = data["createdAt"] as? Timestamp else { return }
            let date = timestamp.dateValue()
            let formatter = DateFormatter()
            formatter.dateFormat = "MMM yyyy"
            DispatchQueue.main.async {
                self.joinedDate = formatter.string(from: date)
            }
        }
    }
    
    private func fetchProfileName() {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        Firestore.firestore().collection("users").document(uid).getDocument { snapshot, _ in
            if let data = snapshot?.data(), let name = data["name"] as? String, !name.isEmpty {
                DispatchQueue.main.async { self.profileName = name }
            } else {
                DispatchQueue.main.async { self.profileName = "Maintenance Staff" }
            }
        }
    }
}

private struct ThemePicker: View {
    @Binding var selectedTheme: String
    
    var body: some View {
        HStack {
            Text("Theme")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(MaintenanceTheme.textPrimary)
            Spacer()
            
            Picker("Theme", selection: $selectedTheme) {
                Text("System").tag("System")
                Text("Light").tag("Light")
                Text("Dark").tag("Dark")
            }
            .pickerStyle(.menu)
            .tint(MaintenanceTheme.tealAccent)
        }
    }
}

// MARK: - Preview
#Preview {
    NavigationStack {
        MaintenanceProfileView()
            .environmentObject(AuthViewModel())
    }
}

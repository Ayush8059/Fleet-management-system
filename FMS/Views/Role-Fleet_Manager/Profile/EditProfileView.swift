import SwiftUI
import FirebaseAuth
import FirebaseFirestore

struct EditProfileView: View {
    @State private var name: String = ""
    @State private var phone: String = ""
    @State private var isLoading = false
    @State private var showAlert = false
    @Environment(\.dismiss) var dismiss

    var body: some View {
        Form {
            Section(header: Text("Personal Info")) {
                TextField("Display Name", text: $name)
                TextField("Phone Number", text: $phone)
                    .keyboardType(.phonePad)
            }
            
            Button(action: saveProfile) {
                if isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity, alignment: .center)
                } else {
                    Text("Save Changes")
                        .frame(maxWidth: .infinity, alignment: .center)
                }
            }
            .disabled(isLoading || (name.isEmpty && phone.isEmpty))
        }
        .navigationTitle("Edit Profile")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: loadProfile)
        .alert("Profile Updated", isPresented: $showAlert) {
            Button("OK", role: .cancel) { dismiss() }
        }
    }

    private func loadProfile() {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        Firestore.firestore().collection("users").document(uid).getDocument { snap, _ in
            if let data = snap?.data() {
                self.name = data["name"] as? String ?? ""
                self.phone = data["phone"] as? String ?? ""
            }
        }
    }

    private func saveProfile() {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        isLoading = true
        Firestore.firestore().collection("users").document(uid).setData([
            "name": name,
            "phone": phone
        ], merge: true) { _ in
            DispatchQueue.main.async {
                self.isLoading = false
                self.showAlert = true
            }
        }
    }
}

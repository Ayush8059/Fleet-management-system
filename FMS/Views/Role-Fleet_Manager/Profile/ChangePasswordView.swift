import SwiftUI
import FirebaseAuth

struct ChangePasswordView: View {
    @EnvironmentObject private var authVM: AuthViewModel
    @State private var email: String = ""
    @Environment(\.dismiss) var dismiss

    var body: some View {
        Form {
            Section(header: Text("Reset Password"), footer: Text("A password reset link will be sent to your registered email address.")) {
                TextField("Email Address", text: $email)
                    .keyboardType(.emailAddress)
                    .autocapitalization(.none)
                    .disabled(true)
            }
            .onAppear {
                if let currentUser = Auth.auth().currentUser {
                    email = currentUser.email ?? ""
                }
            }
            
            if !authVM.errorMessage.isEmpty {
                Text(authVM.errorMessage)
                    .font(.footnote)
                    .foregroundColor(authVM.errorMessage.contains("sent") ? .green : .red)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            
            Button(action: {
                authVM.resetPassword(email: email)
            }) {
                Text("Send Reset Link")
                    .frame(maxWidth: .infinity, alignment: .center)
            }
            .disabled(email.isEmpty)
        }
        .navigationTitle("Security")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear {
            authVM.errorMessage = ""
        }
    }
}

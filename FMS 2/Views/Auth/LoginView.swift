//
//  LoginView.swift
//  FMS
//
//  Created by Prince Rana on 12/03/26.
//

import SwiftUI

struct LoginView: View {
    
    @State private var email: String = ""
    @State private var password: String = ""
    @State private var showOTP: Bool = false
    @State private var errorMessage: String = ""
    
    @StateObject private var authViewModel = AuthViewModel()
    
    var body: some View {
        
        NavigationStack {
            
            VStack(spacing: 20) {
                
                Text("Welcome Back")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                
                Text("Secure role-based access")
                    .foregroundColor(.gray)
                
                // EMAIL FIELD
                TextField("Email", text: $email)
                    .padding()
                    .background(Color.gray.opacity(0.15))
                    .cornerRadius(10)
                
                // PASSWORD FIELD
                SecureField("Password", text: $password)
                    .padding()
                    .background(Color.gray.opacity(0.15))
                    .cornerRadius(10)
                
                // LOGIN BUTTON
                Button {
                    
                    authViewModel.login(email: email, password: password) { success in
                        
                        if success {
                            DispatchQueue.main.async {
                                showOTP = true
                            }
                        } else {
                            errorMessage = "Login Failed"
                        }
                    }
                    
                } label: {
                    Text("Login")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.teal)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                }
                
                if !errorMessage.isEmpty {
                    Text(errorMessage)
                        .foregroundColor(.red)
                }
                
                Spacer()
                
                // NAVIGATION TO OTP SCREEN
                NavigationLink(
                    destination: OTPVerificationView()
                        .environmentObject(authViewModel),
                    isActive: $showOTP
                ) {
                    EmptyView()
                }
                
            }
            .padding()
        }
    }
}

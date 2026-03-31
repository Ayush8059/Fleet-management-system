import Foundation
import FirebaseAuth
import FirebaseFirestore
import FirebaseCore
import GoogleSignIn
import UIKit

class AuthViewModel: ObservableObject {
    
    @Published var isAuthenticated: Bool = false
    @Published var userRole: String = ""
    @Published var userName: String = ""
    @Published var errorMessage: String = ""
    @Published var generatedOTP: String = ""
    @Published var otpEmail: String = ""
    
    private let db = Firestore.firestore()
    
    // MARK: EMAIL LOGIN
    func login(email: String, password: String, completion: @escaping (Bool) -> Void) {

        Auth.auth().signIn(withEmail: email, password: password) { result, error in

            if let error = error {
                print("Login error:", error.localizedDescription)
                completion(false)
                return
            }

            // Step 1 Generate OTP
            let otp = self.generateOTP()
            self.generatedOTP = otp
            self.otpEmail = email

            // Step 2 Send OTP Email
            self.sendOTPEmail(email: email, otp: otp)

            // Step 3 Save OTP in Firestore
            self.db.collection("otp").document(email).setData([
                "otp": otp,
                "createdAt": Timestamp()
            ])

            print("Generated OTP:", otp)

            completion(true)
        }
    }
    func sendOTPEmail(email: String, otp: String) {

        let serviceID = "service_3v868bz"
        let templateID = "template_997fq6d"
        let publicKey = "x7MpoW8A4B6HAMlYq"
        let privateKey = "ehkDd0bxy4iS25xH_r3w7"

        let url = URL(string: "https://api.emailjs.com/api/v1.0/email/send")!

        let parameters: [String: Any] = [
            "service_id": serviceID,
            "template_id": templateID,
            "user_id": publicKey,
            "accessToken": privateKey,
            "template_params": [
                "to_email": email,
                "otp": otp
            ]
        ]

        guard let jsonData = try? JSONSerialization.data(withJSONObject: parameters) else {
            print("❌ JSON Encoding Failed")
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = jsonData

        URLSession.shared.dataTask(with: request) { data, response, error in

            if let error = error {
                print("❌ Email Send Error:", error.localizedDescription)
                return
            }

            if let httpResponse = response as? HTTPURLResponse {
                print("📡 Status Code:", httpResponse.statusCode)
            }

            if let data = data {
                let responseString = String(data: data, encoding: .utf8)
                print("📨 EmailJS Response:", responseString ?? "")
            }

        }.resume()
    }
    func generateOTP() -> String {
        let otp = Int.random(in: 100000...999999)
        print("Generated OTP:", otp)
        return String(otp)
    }
    func verifyOTP(inputOTP: String, completion: @escaping (Bool) -> Void) {

        if inputOTP == generatedOTP {

            // 🔥 USE EMAIL instead of Firebase UID
            let email = otpEmail

            db.collection("users")
                .whereField("email", isEqualTo: email)
                .getDocuments { snapshot, error in

                    guard let document = snapshot?.documents.first else {
                        completion(false)
                        return
                    }

                    let data = document.data()

                    DispatchQueue.main.async {
                        self.userRole = data["role"] as? String ?? ""
                        self.userName = data["name"] as? String ?? ""
                        self.isAuthenticated = true

                        print("✅ Login success, role:", self.userRole)

                        completion(true)
                    }
                }

        } else {
            print("❌ Invalid OTP")
            completion(false)
        }
    }
    // MARK: FORGOT PASSWORD
    func resetPassword(email: String) {
        if email.isEmpty {
            DispatchQueue.main.async {
                self.errorMessage = "Please enter your email."
            }
            return
        }
        
        Auth.auth().sendPasswordReset(withEmail: email) { error in
            DispatchQueue.main.async {
                if let error = error {
                    self.errorMessage = error.localizedDescription
                } else {
                    self.errorMessage = "Password reset email sent. Check your inbox."
                }
            }
        }
    }
    
    // MARK: GOOGLE SIGN IN
    func signInWithGoogle() {
        guard let clientID = FirebaseApp.app()?.options.clientID else {
            print("❌ Firebase client ID not found")
            return
        }
        
        let config = GIDConfiguration(clientID: clientID)
        GIDSignIn.sharedInstance.configuration = config
        
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let rootViewController = scene.windows.first?.rootViewController else {
            print("❌ RootViewController not found")
            return
        }
        
        GIDSignIn.sharedInstance.signIn(withPresenting: rootViewController) { result, error in
            if let error = error {
                print("❌ Google Sign-In Error: \(error.localizedDescription)")
                return
            }
            
            guard let googleUser = result?.user,
                  let idToken = googleUser.idToken?.tokenString else {
                print("❌ Google authentication failed")
                return
            }
            
            let credential = GoogleAuthProvider.credential(
                withIDToken: idToken,
                accessToken: googleUser.accessToken.tokenString
            )
            
            Auth.auth().signIn(with: credential) { authResult, error in
                if let error = error {
                    print("❌ Firebase Google Login Error: \(error.localizedDescription)")
                    return
                }
                
                guard let firebaseUser = authResult?.user else { return }
                let uid = firebaseUser.uid
                
                self.db.collection("users").document(uid).getDocument { snapshot, error in
                    if let error = error {
                        print("❌ Error checking existing user: \(error.localizedDescription)")
                        return
                    }
                    
                    if let data = snapshot?.data() {
                        DispatchQueue.main.async {
                            self.userRole = data["role"] as? String ?? ""
                            self.userName = data["name"] as? String ?? ""
                            self.isAuthenticated = true
                        }
                    } else {
                        let name = firebaseUser.displayName ?? ""
                        let email = firebaseUser.email ?? ""
                        
                        self.createUserAndRoleProfile(uid: uid, name: name, email: email, role: "driver") { success in
                            DispatchQueue.main.async {
                                if success {
                                    self.userRole = "driver"
                                    self.isAuthenticated = true
                                } else {
                                    self.errorMessage = "Failed to create driver profile."
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    
    // MARK: FETCH ROLE
    func fetchUserRole(uid: String) {
        db.collection("users").document(uid).getDocument { snapshot, error in
            if let error = error {
                print("❌ Firestore Error: \(error.localizedDescription)")
                DispatchQueue.main.async {
                    self.errorMessage = error.localizedDescription
                }
                return
            }
            
            guard let data = snapshot?.data() else {
                DispatchQueue.main.async {
                    self.errorMessage = "User role not found."
                }
                return
            }
            
            DispatchQueue.main.async {
                self.userRole = data["role"] as? String ?? ""
                self.userName = data["name"] as? String ?? ""
                self.isAuthenticated = true
            }
        }
    }
    
    // MARK: SIGNUP
    func signup(name: String, email: String, password: String, role: String, completion: @escaping (Bool) -> Void) {
        Auth.auth().createUser(withEmail: email, password: password) { result, error in
            
            if let error = error {
                DispatchQueue.main.async {
                    self.errorMessage = error.localizedDescription
                    completion(false)
                }
                return
            }
            
            guard let user = result?.user else {
                DispatchQueue.main.async {
                    self.errorMessage = "Unable to create user."
                    completion(false)
                }
                return
            }
            
            user.sendEmailVerification { error in
                if let error = error {
                    print("❌ Email verification send failed: \(error.localizedDescription)")
                } else {
                    print("✅ Verification email sent")
                }
            }
            
            self.createUserAndRoleProfile(uid: user.uid, name: name, email: email, role: role) { success in
                DispatchQueue.main.async {
                    if !success {
                        self.errorMessage = "Account created, but role profile could not be saved."
                    }
                    completion(success)
                }
            }
        }
    }
    
    // MARK: CREATE USERS + ROLE PROFILE
    private func createUserAndRoleProfile(uid: String, name: String, email: String, role: String, completion: @escaping (Bool) -> Void) {
        
        let batch = db.batch()
        let createdAt = Timestamp()
        
        let cleanedRole = role.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let normalizedRole: String
        
        switch cleanedRole {
        case "driver":
            normalizedRole = "driver"
        case "maintenance", "maintainance":
            normalizedRole = "maintenance"
        case "fleet manager", "fleetmanager", "fleet_manager":
            normalizedRole = "fleetmanager"
        default:
            print("❌ Invalid role: \(role)")
            completion(false)
            return
        }
        
        let userRef = db.collection("users").document(uid)
        batch.setData([
            "uid": uid,
            "name": name,
            "email": email,
            "role": normalizedRole,
            "createdAt": createdAt
        ], forDocument: userRef, merge: true)
        
        switch normalizedRole {
            
        case "driver":
            let driverRef = db.collection("drivers").document(uid)
            batch.setData([
                "id": uid,
                "uid": uid,
                "userId": uid,
                "name": name,
                "email": email,
                "role": "driver",
                "age": "",
                "address": "",
                "mobileNumber": "",
                "licenseID": "",
                "vehicleType": [],
                "totalTrips": 0,
                "experienceInYears": 0,
                "distanceTraveled": "0 km",
                "driverStatus": "available",
                "createdAt": createdAt
            ], forDocument: driverRef, merge: true)
            
        case "maintenance":
            let maintenanceRef = db.collection("maintenance").document(uid)
            batch.setData([
                "id": uid,
                "uid": uid,
                "userId": uid,
                "name": name,
                "email": email,
                "role": "maintenance",
                "mobileNumber": "",
                "address": "",
                "specialization": "",
                "status": "available",
                "assignedRequests": 0,
                "createdAt": createdAt
            ], forDocument: maintenanceRef, merge: true)
            
        case "fleetmanager":
            let fleetManagerRef = db.collection("fleetManagers").document(uid)
            batch.setData([
                "id": uid,
                "uid": uid,
                "userId": uid,
                "name": name,
                "email": email,
                "role": "fleetmanager",
                "mobileNumber": "",
                "operationalCenter": "",
                "managedDrivers": 0,
                "managedVehicles": 0,
                "createdAt": createdAt
            ], forDocument: fleetManagerRef, merge: true)
            
        default:
            completion(false)
            return
        }
        
        batch.commit { error in
            if let error = error {
                print("❌ Error creating user + role profile: \(error.localizedDescription)")
                completion(false)
            } else {
                print("✅ User and role profile created successfully for role: \(normalizedRole)")
                completion(true)
            }
        }
    }
    
    // MARK: LOGOUT
    func logout() {
        do {
            try Auth.auth().signOut()
            DispatchQueue.main.async {
                self.isAuthenticated = false
                self.userRole = ""
                self.userName = ""
                self.errorMessage = ""
            }
        } catch {
            DispatchQueue.main.async {
                self.errorMessage = error.localizedDescription
            }
        }
    }
}

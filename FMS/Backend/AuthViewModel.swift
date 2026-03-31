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
    @Published var mustResetPassword: Bool = false
    /// True while email/password sign-in succeeded but OTP has not been verified yet — avoids auth listener restoring session and skipping OTP.
    @Published private(set) var pendingEmailOTPVerification: Bool = false
    
    private let db = Firestore.firestore()
    private var authStateListenerHandle: AuthStateDidChangeListenerHandle?

    private func normalizedEmail(_ email: String) -> String {
        email.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    // MARK: - Init
    
    init() {
        authStateListenerHandle = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            guard let self = self else { return }
            DispatchQueue.main.async {
                if let user = user {
                    // Email login: session exists before OTP; don't fetch role until verifyOTP.
                    if self.pendingEmailOTPVerification { return }
                    self.fetchUserRole(uid: user.uid, email: user.email)
                } else {
                    self.isAuthenticated = false
                    self.userRole = ""
                    self.userName = ""
                    self.mustResetPassword = false
                    self.pendingEmailOTPVerification = false
                }
            }
        }
    }
    
    deinit {
        if let handle = authStateListenerHandle {
            Auth.auth().removeStateDidChangeListener(handle)
        }
    }
    
    func checkUserSession() {
        guard let currentUser = Auth.auth().currentUser else { return }
        if pendingEmailOTPVerification { return }
        fetchUserRole(uid: currentUser.uid, email: currentUser.email)
    }

    private func setPendingEmailOTPVerification(_ value: Bool) {
        if Thread.isMainThread {
            pendingEmailOTPVerification = value
        } else {
            DispatchQueue.main.sync {
                pendingEmailOTPVerification = value
            }
        }
    }
    
    // MARK: EMAIL LOGIN
    func login(email: String, password: String, completion: @escaping (Bool) -> Void) {
        // Set before signIn: auth state listener may fire before this completion handler runs.
        setPendingEmailOTPVerification(true)
        let normalizedLoginEmail = normalizedEmail(email)

        Auth.auth().signIn(withEmail: email, password: password) { result, error in

            if let error = error {
                print("Login error:", error.localizedDescription)
                DispatchQueue.main.async {
                    self.setPendingEmailOTPVerification(false)
                    self.errorMessage = error.localizedDescription
                }
                completion(false)
                return
            }

            // Step 1 Generate OTP
            let otp = self.generateOTP()
            self.generatedOTP = otp
            self.otpEmail = normalizedLoginEmail

            // Step 2 Send OTP Email
            self.sendOTPEmail(email: normalizedLoginEmail, otp: otp)

            // Step 3 Save OTP in Firestore
            self.db.collection("otp").document(normalizedLoginEmail).setData([
                "otp": otp,
                "createdAt": Timestamp()
            ])

            print("Generated OTP:", otp) // 🔥 Re-enabled as requested

            completion(true)
        }
    }
    func sendOTPEmail(email: String, otp: String) {

        let serviceID = "service_ccyxwwo"
        let templateID = "template_3h572h8"
        let publicKey = "mAGI9Tgi2zkiZ2C5p"
        let privateKey = "L-e3GcJ8MJ6NUwuMV9xQw"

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
            // print("❌ JSON Encoding Failed")
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = jsonData

        URLSession.shared.dataTask(with: request) { data, response, _ in

            if data != nil {
                // print("✅ Data received")
            }

            if response != nil {
                // print("📡 Response received")
            }

        }.resume()
    }
    func generateOTP() -> String {
        let otp = Int.random(in: 100000...999999)
        print("Generated OTP:", otp) // 🔥 Re-enabled as requested
        return String(otp)
    }
    func verifyOTP(inputOTP: String, completion: @escaping (Bool) -> Void) {
        let email = normalizedEmail(otpEmail)
        let enteredOTP = inputOTP.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !email.isEmpty else {
            DispatchQueue.main.async {
                self.errorMessage = "Missing email for OTP verification. Please sign in again."
            }
            completion(false)
            return
        }

        db.collection("otp").document(email).getDocument { snapshot, error in
            if error != nil {
                // print("❌ OTP fetch error: \(error.localizedDescription)")
                DispatchQueue.main.async {
                    self.errorMessage = "Unable to verify OTP right now. Please try again."
                }
                completion(false)
                return
            }

            let storedOTPString = snapshot?.data()?["otp"] as? String
            let storedOTPNumber = snapshot?.data()?["otp"] as? Int
            let storedOTP = storedOTPString ?? storedOTPNumber.map(String.init)
            let otpMatches = (storedOTP == enteredOTP) || (enteredOTP == self.generatedOTP)

            guard otpMatches else {
                // print("❌ Invalid OTP")
                DispatchQueue.main.async {
                    self.errorMessage = "Invalid OTP. Please try again."
                }
                completion(false)
                return
            }

            self.db.collection("users")
                .whereField("email", isEqualTo: email)
                .limit(to: 1)
                .getDocuments { snapshot, _ in
                    if let document = snapshot?.documents.first {
                        self.applyVerifiedUserProfile(data: document.data(), completion: completion)
                        return
                    }

                    // Fallback: user profile keyed by auth UID in `users/{uid}`
                    if let uid = Auth.auth().currentUser?.uid {
                        self.db.collection("users").document(uid).getDocument { uidSnapshot, _ in
                            if let data = uidSnapshot?.data(), uidSnapshot?.exists == true {
                                self.applyVerifiedUserProfile(data: data, completion: completion)
                                return
                            }

                            DispatchQueue.main.async {
                                self.errorMessage = "OTP is valid, but no user profile exists in Firestore users collection. Please create users/{uid} with role, name, email."
                            }
                            completion(false)
                        }
                        return
                    }

                    DispatchQueue.main.async {
                        self.errorMessage = "OTP is valid, but user profile lookup failed."
                    }
                    completion(false)
                }
        }
    }

    private func applyVerifiedUserProfile(data: [String: Any], completion: @escaping (Bool) -> Void) {
        DispatchQueue.main.async {
            self.pendingEmailOTPVerification = false
            self.userRole = data["role"] as? String ?? ""
            self.userName = data["name"] as? String ?? ""

            let needsReset = data["mustResetPassword"] as? Bool ?? false
            if self.userRole == "fleetmanager" && needsReset {
                self.mustResetPassword = true
            } else {
                self.isAuthenticated = true
            }

            self.errorMessage = ""
            // print("✅ Login success, role:", self.userRole)
            completion(true)
        }
    }

    func resendOTPForCurrentEmail(completion: ((Bool) -> Void)? = nil) {
        let email = normalizedEmail(otpEmail)
        guard !email.isEmpty else {
            completion?(false)
            return
        }

        let newOTP = generateOTP()
        generatedOTP = newOTP
        otpEmail = email
        sendOTPEmail(email: email, otp: newOTP)
        db.collection("otp").document(email).setData([
            "otp": newOTP,
            "createdAt": Timestamp()
        ], merge: true) { error in
            if error != nil {
                // print("❌ OTP save error on resend: \(error.localizedDescription)")
                completion?(false)
                return
            }
            completion?(true)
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
    
    /// Called when a fleet manager logs in for the first time and must reset their password.
    func completeFirstLoginReset() {
        let email = otpEmail.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        
        Auth.auth().sendPasswordReset(withEmail: email) { [weak self] error in
            guard let self = self else { return }
            if error == nil {
                // Clear the flag in Firestore
                self.db.collection("users")
                    .whereField("email", isEqualTo: email)
                    .getDocuments { snapshot, _ in
                        if let doc = snapshot?.documents.first {
                            doc.reference.updateData(["mustResetPassword": false])
                        }
                    }
            }
            // Sign out so they can log in with new password
            try? Auth.auth().signOut()
            DispatchQueue.main.async {
                self.mustResetPassword = false
                self.isAuthenticated = false
                self.errorMessage = error?.localizedDescription ?? "Password reset email sent. Please check your inbox and log in with your new password."
            }
        }
    }
    
    // MARK: GOOGLE SIGN IN
    func signInWithGoogle() {
        guard let clientID = FirebaseApp.app()?.options.clientID else {
            // print("❌ Firebase client ID not found")
            return
        }
        
        let config = GIDConfiguration(clientID: clientID)
        GIDSignIn.sharedInstance.configuration = config
        
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let rootViewController = scene.windows.first?.rootViewController else {
            // print("❌ RootViewController not found")
            return
        }
        
        GIDSignIn.sharedInstance.signIn(withPresenting: rootViewController) { result, error in
            if error != nil {
                // print("❌ Google Sign-In Error: \(error.localizedDescription)")
                return
            }
            
            guard let googleUser = result?.user,
                  let idToken = googleUser.idToken?.tokenString else {
                // print("❌ Google authentication failed")
                return
            }
            
            let credential = GoogleAuthProvider.credential(
                withIDToken: idToken,
                accessToken: googleUser.accessToken.tokenString
            )
            
            Auth.auth().signIn(with: credential) { authResult, error in
                if error != nil {
                    // print("❌ Firebase Google Login Error: \(error.localizedDescription)")
                    return
                }
                
                guard let firebaseUser = authResult?.user else { return }
                let uid = firebaseUser.uid
                
                self.db.collection("users").document(uid).getDocument { snapshot, error in
                    if error != nil {
                        // print("❌ Error checking existing user: \(error.localizedDescription)")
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
    func fetchUserRole(uid: String, email: String? = nil) {
        db.collection("users").document(uid).getDocument { snapshot, error in
            if error != nil {
                DispatchQueue.main.async {
                    self.errorMessage = error?.localizedDescription ?? "Unknown error"
                }
                return
            }

            if let data = snapshot?.data(), snapshot?.exists == true {
                self.applyUserProfile(from: data)
                return
            }

            // Fallback: some accounts may be keyed by email query only (legacy / bad imports)
            let normalizedEmail = email?.lowercased().trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            guard !normalizedEmail.isEmpty else {
                DispatchQueue.main.async {
                    self.errorMessage = "User role not found."
                }
                return
            }

            self.db.collection("users")
                .whereField("email", isEqualTo: normalizedEmail)
                .limit(to: 1)
                .getDocuments { snap, err in
                    if let err = err {
                        // print("❌ Firestore Error (email lookup): \(err.localizedDescription)")
                        DispatchQueue.main.async {
                            self.errorMessage = err.localizedDescription
                        }
                        return
                    }
                    guard let doc = snap?.documents.first else {
                        DispatchQueue.main.async {
                            self.errorMessage = "User role not found."
                        }
                        return
                    }
                    self.applyUserProfile(from: doc.data())
                }
        }
    }

    private func applyUserProfile(from data: [String: Any]) {
        DispatchQueue.main.async {
            self.userRole = data["role"] as? String ?? ""
            self.userName = data["name"] as? String ?? ""

            let needsReset = data["mustResetPassword"] as? Bool ?? false
            if self.userRole == "fleetmanager" && needsReset {
                self.mustResetPassword = true
                self.isAuthenticated = false
            } else {
                self.mustResetPassword = false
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
                if error != nil {
                    // print("❌ Email verification send failed: \(error.localizedDescription)")
                } else {
                    // print("✅ Verification email sent")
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
            // print("❌ Invalid role: \(role)")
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
            if error != nil {
                // print("❌ Error creating user + role profile: \(error.localizedDescription)")
                completion(false)
            } else {
                // print("✅ User and role profile created successfully for role: \(normalizedRole)")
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
                self.pendingEmailOTPVerification = false
            }
        } catch {
            DispatchQueue.main.async {
                self.errorMessage = error.localizedDescription
            }
        }
    }
}


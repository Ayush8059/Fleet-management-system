import SwiftUI

// MARK: - Theme

private enum FleetTheme {
    static let accent        = Color(red: 0.10, green: 0.75, blue: 0.80)
    static let accentDark    = Color(red: 0.12, green: 0.64, blue: 0.65)
    static let textPrimary   = Color.primary
    static let textSecondary = Color.secondary
}

// MARK: - Shared helpers

private struct GradientBackground: View {
    var body: some View {
        Color(.systemGroupedBackground)
            .ignoresSafeArea()
    }
}

private struct PrimaryButton: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: systemImage)
                Text(title).fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .foregroundStyle(.white)
            .background(
                LinearGradient(
                    colors: [FleetTheme.accent, FleetTheme.accentDark],
                    startPoint: .leading,
                    endPoint: .trailing
                ),
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
            .shadow(color: FleetTheme.accent.opacity(0.22), radius: 10, x: 0, y: 5)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Splash screen

private struct FleetSplashView: View {
    var onGetStarted: () -> Void

    var body: some View {
        ZStack {
            GradientBackground()

            VStack(spacing: 24) {
                Spacer(minLength: 0)

                VStack(spacing: 14) {
                    Image(systemName: "truck.box.fill")
                        .font(.system(size: 40, weight: .semibold))
                        .foregroundStyle(FleetTheme.accent)
                        .frame(width: 88, height: 88)
                        .background(
                            .regularMaterial,
                            in: RoundedRectangle(cornerRadius: 22, style: .continuous)
                        )

                    Text("Fleet Management")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundStyle(FleetTheme.textPrimary)

                    Text("Enterprise fleet operations, built for iOS")
                        .font(.subheadline)
                        .foregroundStyle(FleetTheme.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(24)
                .frame(maxWidth: .infinity)
                .background(
                    .regularMaterial,
                    in: RoundedRectangle(cornerRadius: 24, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(Color.white.opacity(0.15), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.06), radius: 8, x: 0, y: 4)

                VStack(spacing: 10) {
                    PrimaryButton(
                        title: "Let's Get Started",
                        systemImage: "arrow.right"
                    ) {
                        onGetStarted()
                    }
                    Text("Continue to sign in and manage your fleet")
                        .font(.caption)
                        .foregroundStyle(FleetTheme.textSecondary)
                        .frame(maxWidth: .infinity)
                }
                .padding(16)
                .background(
                    .regularMaterial,
                    in: RoundedRectangle(cornerRadius: 22, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(Color.white.opacity(0.15), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.06), radius: 8, x: 0, y: 4)

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

// MARK: - Auth Root

struct AuthView: View {
    @EnvironmentObject var authVM: AuthViewModel

    @State private var showIntro = true
    @State private var email = ""
    @State private var password = ""
    @State private var showPassword = false
    @State private var rememberMe = false
    @State private var isLoading = false
    @State private var isButtonPressed = false
    @State private var emailError = ""
    @State private var passwordError = ""
    
    @State private var showResetSheet = false
    @FocusState private var focusedField: AuthInputField?
    @State private var showOTP = false
    @State private var loginEmailForOTP = ""

    enum AuthInputField: Hashable {
        case email
        case password
    }

    var body: some View {
        if authVM.isAuthenticated {
            if authVM.userRole == "driver" {
                DriverTabView()
            } else if authVM.userRole == "maintenance" {
                NavigationStack {
                    MaintenanceTabBar()
                }
            } else {
                MainTabView()
            }
        } else {
            Group {
                if showIntro {
                    FleetSplashView {
                        withAnimation(.easeInOut(duration: 0.2)) { showIntro = false }
                    }
                } else {
                    authFormScreen
                }
            }
            .sheet(isPresented: $showResetSheet) {
                ResetPasswordSheet(
                    email: $email,
                    accent: FleetTheme.accent,
                    onSend: {
                        authVM.resetPassword(email: email)
                        showResetSheet = false
                    },
                    onDismiss: { showResetSheet = false }
                )
            }
        }
    }

    // MARK: - Auth Form Screen

    private var authFormScreen: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 24) {
                        authHeaderSection
                        authCardSection
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 20)
                    .padding(.bottom, 32)
                    .frame(maxWidth: 420)
                    .frame(maxWidth: .infinity)
                }

                NavigationLink(
                    destination: OTPVerificationView().environmentObject(authVM),
                    isActive: $showOTP
                ) {
                    EmptyView()
                }
            }
            .navigationBarHidden(true)
        }
    }

    // MARK: - Header Section

    private var authHeaderSection: some View {
        VStack(spacing: 12) {
            Image(systemName: "truck.box.fill")
                .font(.system(size: 32, weight: .semibold))
                .foregroundStyle(FleetTheme.accent)
                .frame(width: 68, height: 68)
                .background(
                    FleetTheme.accent.opacity(0.12),
                    in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                )
                .padding(.bottom, 4)

            VStack(spacing: 6) {
                Text("Welcome back")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(.primary)

                Text("Access your fleet dashboard and manage operations.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary.opacity(0.6))
                    .multilineTextAlignment(.center)
            }
        }
    }

    // MARK: - Auth Card Section

    private var authCardSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            
            // ── Email Field ──
            VStack(alignment: .leading, spacing: 8) {
                ZStack(alignment: .topLeading) {
                    // Border
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(focusedField == .email ? FleetTheme.accent : Color.primary.opacity(0.15), lineWidth: focusedField == .email ? 2 : 1)
                        .frame(height: 56)

                    HStack(spacing: 12) {
                        Image(systemName: "envelope")
                            .font(.system(size: 16))
                            .foregroundStyle(focusedField == .email ? FleetTheme.accent : .secondary)
                            .frame(width: 20)

                        TextField("", text: $email)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .textContentType(.emailAddress)
                            .focused($focusedField, equals: .email)
                            .submitLabel(.next)
                            .onSubmit { focusedField = .password }
                            .font(.body)
                    }
                    .padding(.horizontal, 16)
                    .frame(height: 56)

                    // Floating Label
                    Text("Email")
                        .font(focusedField == .email || !email.isEmpty ? .caption.weight(.semibold) : .body)
                        .foregroundStyle(focusedField == .email ? FleetTheme.accent : .secondary)
                        .padding(.horizontal, 6)
                        .background(focusedField == .email || !email.isEmpty ? Color(.systemGroupedBackground) : Color.clear)
                        .offset(x: focusedField == .email || !email.isEmpty ? 12 : 48, 
                                y: focusedField == .email || !email.isEmpty ? -9 : 18)
                        .onTapGesture { focusedField = .email }
                }
                .animation(.spring(response: 0.25, dampingFraction: 0.75), value: focusedField)
                .animation(.spring(response: 0.25, dampingFraction: 0.75), value: email)
                
                if !emailError.isEmpty {
                    Text(emailError).font(.caption).foregroundStyle(.red).padding(.leading, 4)
                }
            }

            // ── Password Field ──
            VStack(alignment: .leading, spacing: 8) {
                ZStack(alignment: .topLeading) {
                    // Border
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(focusedField == .password ? FleetTheme.accent : Color.primary.opacity(0.15), lineWidth: focusedField == .password ? 2 : 1)
                        .frame(height: 56)

                    HStack(spacing: 12) {
                        Image(systemName: "lock")
                            .font(.system(size: 16))
                            .foregroundStyle(focusedField == .password ? FleetTheme.accent : .secondary)
                            .frame(width: 20)

                        Group {
                            if showPassword {
                                TextField("", text: $password)
                            } else {
                                SecureField("", text: $password)
                            }
                        }
                        .focused($focusedField, equals: .password)
                        .submitLabel(.go)
                        .onSubmit { performPrimaryAuthAction() }
                        .font(.body)

                        Button { showPassword.toggle() } label: {
                            Image(systemName: showPassword ? "eye" : "eye.slash")
                                .font(.system(size: 16))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.horizontal, 16)
                    .frame(height: 56)

                    // Floating Label
                    Text("Password")
                        .font(focusedField == .password || !password.isEmpty ? .caption.weight(.semibold) : .body)
                        .foregroundStyle(focusedField == .password ? FleetTheme.accent : .secondary)
                        .padding(.horizontal, 6)
                        .background(focusedField == .password || !password.isEmpty ? Color(.systemGroupedBackground) : Color.clear)
                        .offset(x: focusedField == .password || !password.isEmpty ? 12 : 48, 
                                y: focusedField == .password || !password.isEmpty ? -9 : 18)
                        .onTapGesture { focusedField = .password }
                }
                .animation(.spring(response: 0.25, dampingFraction: 0.75), value: focusedField)
                .animation(.spring(response: 0.25, dampingFraction: 0.75), value: password)

                if !passwordError.isEmpty {
                    Text(passwordError).font(.caption).foregroundStyle(.red).padding(.leading, 4)
                }
            }

            // ── Remember Me & Forgot Password ──
            HStack {
                Button { rememberMe.toggle() } label: {
                    HStack(spacing: 8) {
                        Image(systemName: rememberMe ? "checkmark.square.fill" : "square")
                            .foregroundStyle(rememberMe ? FleetTheme.accent : .secondary)
                        Text("Remember me")
                            .font(.subheadline)
                            .foregroundStyle(.primary)
                    }
                }
                .buttonStyle(.plain)

                Spacer()

                Button("Forgot Password?") {
                    focusedField = nil
                    showResetSheet = true
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(FleetTheme.accent)
            }

            // ── Sign In Button ──
            Button { performPrimaryAuthAction() } label: {
                HStack(spacing: 10) {
                    if isLoading {
                        ProgressView().tint(.white)
                    } else {
                        Text("Sign In")
                    }
                }
                .font(.headline.weight(.semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(
                    LinearGradient(
                        colors: [FleetTheme.accent, FleetTheme.accentDark],
                        startPoint: .leading,
                        endPoint: .trailing
                    ),
                    in: Capsule()
                )
                .shadow(color: FleetTheme.accent.opacity(0.15), radius: 8, x: 0, y: 4)
            }
            .buttonStyle(.plain)
            .scaleEffect(isButtonPressed ? 0.96 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: isButtonPressed)
            .simultaneousGesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in isButtonPressed = true }
                    .onEnded { _ in isButtonPressed = false }
            )
            .disabled(isLoading)

            // ── OR Divider ──
            HStack(spacing: 12) {
                Rectangle().frame(height: 0.5).foregroundStyle(Color.primary.opacity(0.1))
                Text("OR").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                Rectangle().frame(height: 0.5).foregroundStyle(Color.primary.opacity(0.1))
            }
            .padding(.vertical, 8)

            // ── Google Button ──
            Button { authVM.signInWithGoogle() } label: {
                HStack(spacing: 12) {
                    Image("google")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 20, height: 20)
                    Text("Continue with Google")
                        .font(.subheadline.weight(.semibold))
                }
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(Color(.systemBackground), in: Capsule())
                .overlay(Capsule().stroke(Color.primary.opacity(0.15), lineWidth: 1))
            }
            .buttonStyle(.plain)
            .foregroundStyle(.primary)
            
            if !authVM.errorMessage.isEmpty {
                Text(authVM.errorMessage)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity, alignment: .center)
            }
        }
    }

    // MARK: - Actions

    private func performPrimaryAuthAction() {
        emailError = ""
        passwordError = ""
        
        if email.isEmpty { emailError = "Email is required" }
        else if !email.contains("@") { emailError = "Invalid email format" }
        
        if password.isEmpty { passwordError = "Password is required" }
        else if password.count < 6 { passwordError = "Min 6 characters required" }
        
        guard emailError.isEmpty && passwordError.isEmpty else { return }
        
        isLoading = true
        authVM.login(email: email, password: password) { success in
            isLoading = false
            if success {
                showOTP = true
            }
        }
    }
}

// MARK: - Reset Password Sheet

private struct ResetPasswordSheet: View {
    @Binding var email: String
    let accent: Color
    let onSend: () -> Void
    let onDismiss: () -> Void

    @FocusState private var emailFocused: Bool
    @State private var isPressed: Bool = false

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 24) {
                    HStack {
                        Spacer()
                        ZStack {
                            Circle().fill(.ultraThinMaterial).frame(width: 90, height: 90)
                            Image(systemName: "lock.rotation")
                                .font(.system(size: 36)).foregroundStyle(accent)
                        }
                        Spacer()
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Reset Password").font(.largeTitle).fontWeight(.bold)
                        Text("Enter your email and we'll send a secure reset link.")
                            .font(.body).foregroundStyle(.secondary)
                    }

                    TextField("Email address", text: $email)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                        .focused($emailFocused)
                        .padding()
                        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.primary.opacity(0.1)))

                    Button(action: onSend) {
                        Text("Send Reset Link")
                            .font(.headline).foregroundStyle(.white)
                            .frame(maxWidth: .infinity).frame(height: 52)
                            .background(accent, in: RoundedRectangle(cornerRadius: 16))
                            .shadow(color: accent.opacity(0.3), radius: 10, y: 4)
                    }
                    .buttonStyle(.plain)
                    .scaleEffect(isPressed ? 0.97 : 1.0)
                    .animation(.spring(), value: isPressed)
                    .simultaneousGesture(DragGesture(minimumDistance: 0).onChanged { _ in isPressed = true }.onEnded { _ in isPressed = false })
                }
                .padding(24)
            }
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onDismiss).foregroundStyle(accent)
                }
            }
            .onAppear { emailFocused = true }
        }
    }
}

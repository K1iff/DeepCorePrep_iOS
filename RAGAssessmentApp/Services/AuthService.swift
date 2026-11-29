import Foundation
import Supabase
import Combine

@MainActor
class AuthService: ObservableObject {
    static let shared = AuthService()

    @Published var currentUser: User?
    @Published var currentSession: Session?
    @Published var userRole: UserRole?
    @Published var isAuthenticated = false
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let supabase = SupabaseManager.shared.client
    private var cancellables = Set<AnyCancellable>()

    private init() {
        setupAuthListener()
        Task {
            await checkExistingSession()
        }
    }

    private func setupAuthListener() {
        supabase.auth.authStateChanges
            .receive(on: DispatchQueue.main)
            .sink { [weak self] event, session in
                Task { @MainActor in
                    self?.handleAuthStateChange(event: event, session: session)
                }
            }
            .store(in: &cancellables)
    }

    private func handleAuthStateChange(event: AuthChangeEvent, session: Session?) async {
        currentSession = session
        if let session = session {
            await fetchUserProfile(userId: session.user.id)
            isAuthenticated = true
        } else {
            currentUser = nil
            userRole = nil
            isAuthenticated = false
        }
    }

    private func checkExistingSession() async {
        do {
            let session = try await supabase.auth.session
            currentSession = session
            await fetchUserProfile(userId: session.user.id)
            isAuthenticated = true
        } catch {
            // No existing session
            isAuthenticated = false
        }
    }

    func signIn(email: String, password: String) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let session = try await supabase.auth.signIn(email: email, password: password)
            currentSession = session
            await fetchUserProfile(userId: session.user.id)
            isAuthenticated = true
        } catch {
            errorMessage = error.localizedDescription
            // Log failed attempt
            await logAuditEvent(
                email: email,
                role: "Unauthenticated",
                action: "Failed login attempt (Invalid credentials)",
                type: "Security",
                severity: "Warning"
            )
        }
    }

    func signOut() async {
        isLoading = true
        defer { isLoading = false }

        do {
            try await supabase.auth.signOut()
            currentUser = nil
            currentSession = nil
            userRole = nil
            isAuthenticated = false
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func fetchUserProfile(userId: String) async {
        do {
            let user: User = try await supabase
                .from("Users")
                .select()
                .eq("user_id", value: userId)
                .single()
                .execute()
                .value

            currentUser = user

            // Determine role
            if let role = user.role {
                userRole = role
            } else {
                // Try to get from metadata
                if let metadataRole = supabase.auth.currentUser?.userMetadata["role"],
                   let role = UserRole.from(raw: metadataRole) {
                    userRole = role
                } else if let appMetadataRole = supabase.auth.currentUser?.appMetadata["role"],
                          let role = UserRole.from(raw: appMetadataRole) {
                    userRole = role
                }
            }

            // Update last login
            try? await supabase
                .from("Users")
                .update(["last_login": ISO8601DateFormatter().string(from: Date())])
                .eq("user_id", value: userId)
                .execute()

            // Log successful login
            if let role = userRole {
                await logAuditEvent(
                    email: user.email ?? "",
                    role: role.displayName,
                    action: "Successful user login",
                    type: "User Activity",
                    severity: "Info"
                )
            }

        } catch {
            print("Failed to fetch user profile: \(error)")
        }
    }

    private func logAuditEvent(email: String, role: String, action: String, type: String, severity: String) async {
        let log = AuditLog(
            userEmail: email,
            role: role,
            action: action,
            type: type,
            severity: severity,
            ipAddress: "Client IP",
            userAgent: "iOS App"
        )

        try? await supabase
            .from("AuditLogs")
            .insert(log)
            .execute()
    }

    var homeRoute: String {
        userRole?.homeRoute ?? "/login"
    }
}

struct AuditLog: Codable {
    let userEmail: String
    let role: String
    let action: String
    let type: String
    let severity: String
    let ipAddress: String
    let userAgent: String

    enum CodingKeys: String, CodingKey {
        case userEmail = "user_email"
        case role
        case action
        case type
        case severity
        case ipAddress = "ip_address"
        case userAgent = "user_agent"
    }
}
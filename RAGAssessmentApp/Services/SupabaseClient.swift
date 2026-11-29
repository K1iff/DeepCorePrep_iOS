import Foundation
import Supabase

class SupabaseManager {
    static let shared = SupabaseManager()

    let client: SupabaseClient

    private init() {
        // These should be configured in your Info.plist or via environment
        let supabaseURL = URL(string: "https://your-project.supabase.co")!
        let supabaseKey = "your-anon-key"

        self.client = SupabaseClient(
            supabaseURL: supabaseURL,
            supabaseKey: supabaseKey
        )
    }

    // MARK: - Auth

    var currentUser: User? {
        client.auth.currentUser
    }

    var currentSession: Session? {
        client.auth.currentSession
    }

    func signIn(email: String, password: String) async throws -> Session {
        let session = try await client.auth.signIn(email: email, password: password)
        return session
    }

    func signOut() async throws {
        try await client.auth.signOut()
    }

    func getUser() async throws -> User {
        try await client.auth.user()
    }

    func updateUser(data: [String: AnyJSON]) async throws -> User {
        try await client.auth.update(user: UserAttributes(data: data))
    }

    // MARK: - Database

    func from(_ table: String) -> PostgrestQueryBuilder {
        client.from(table)
    }

    // MARK: - Realtime

    func channel(_ name: String) -> RealtimeChannel {
        client.channel(name)
    }

    // MARK: - Storage

    func storage(from bucket: String) -> SupabaseStorageClient {
        client.storage.from(bucket)
    }
}
import SwiftUI
import Supabase

@main
struct RAGAssessmentApp: App {
    @StateObject private var authService = AuthService.shared
    @StateObject private var examService = ExamService.shared

    init() {
        // Configure Supabase
        SupabaseManager.shared
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(authService)
                .environmentObject(examService)
                .preferredColorScheme(.light)
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var authService: AuthService
    @EnvironmentObject var examService: ExamService

    var body: some View {
        Group {
            if authService.isLoading {
                LoadingView(message: "Loading...")
            } else if authService.isAuthenticated {
                MainTabView()
            } else {
                LoginView()
            }
        }
        .animation(.easeInOut(duration: 0.3), value: authService.isAuthenticated)
        .animation(.easeInOut(duration: 0.3), value: authService.isLoading)
    }
}

struct LoadingView: View {
    let message: String

    var body: some View {
        ZStack {
            Color(.systemBackground)
                .ignoresSafeArea()

            VStack(spacing: 16) {
                ProgressView()
                    .scaleEffect(1.5)
                    .tint(.blue)

                Text(message)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .fontWeight(.medium)
            }
        }
    }
}
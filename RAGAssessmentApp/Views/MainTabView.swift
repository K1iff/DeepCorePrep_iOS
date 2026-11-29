import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var authService: AuthService

    var body: some View {
        Group {
            switch authService.userRole {
            case .learner:
                LearnerTabView()
            case .faculty:
                FacultyTabView()
            case .admin:
                AdminTabView()
            case .none:
                LoginView()
            }
        }
    }
}

// MARK: - Learner Tab View

struct LearnerTabView: View {
    var body: some View {
        TabView {
            LearnerDashboardView()
                .tabItem {
                    Label("Home", systemImage: "house.fill")
                }

            LearnerExamsView()
                .tabItem {
                    Label("Exams", systemImage: "doc.text.fill")
                }

            LearnerPerformanceView()
                .tabItem {
                    Label("Performance", systemImage: "chart.line.uptrend.xyaxis")
                }

            LearnerRoadmapView()
                .tabItem {
                    Label("Roadmap", systemImage: "map.fill")
                }

            LearnerMaterialsView()
                .tabItem {
                    Label("Materials", systemImage: "book.fill")
                }
        }
        .tint(.blue)
    }
}

// MARK: - Faculty Tab View

struct FacultyTabView: View {
    var body: some View {
        TabView {
            FacultyDashboardView()
                .tabItem {
                    Label("Dashboard", systemImage: "square.grid.2x2.fill")
                }

            FacultyExamsView()
                .tabItem {
                    Label("Exams", systemImage: "doc.text.fill")
                }

            FacultyMaterialsView()
                .tabItem {
                    Label("Materials", systemImage: "book.fill")
                }

            FacultyAnalyticsView()
                .tabItem {
                    Label("Analytics", systemImage: "chart.bar.fill")
                }
        }
        .tint(.blue)
    }
}

// MARK: - Admin Tab View

struct AdminTabView: View {
    var body: some View {
        TabView {
            AdminDashboardView()
                .tabItem {
                    Label("Overview", systemImage: "chart.bar.fill")
                }

            AdminUsersView()
                .tabItem {
                    Label("Users", systemImage: "person.2.fill")
                }

            AdminCohortsView()
                .tabItem {
                    Label("Cohorts", systemImage: "person.3.fill")
                }

            AdminRAGView()
                .tabItem {
                    Label("RAG", systemImage: "brain.head.profile")
                }

            AdminSettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
        }
        .tint(.purple)
    }
}
import SwiftUI

struct FacultyDashboardView: View {
    @EnvironmentObject var authService: AuthService
    @EnvironmentObject var examService: ExamService
    @State private var dashboardData: FacultyDashboardData = FacultyDashboardData()
    @State private var isLoading = true
    @State private var isNavigating = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()

                if isLoading {
                    LoadingView(message: "Loading dashboard overview...")
                } else {
                    ScrollView {
                        VStack(spacing: 20) {
                            // Header
                            headerSection

                            // Stats Grid
                            LazyVGrid(columns: [
                                GridItem(.flexible()),
                                GridItem(.flexible())
                            ], spacing: 16) {
                                StatCard(
                                    title: "Total Exams",
                                    value: "\(dashboardData.totalExams)",
                                    icon: "doc.text.fill",
                                    color: .blue,
                                    action: { /* Navigate to exams */ }
                                )

                                StatCard(
                                    title: "Active Exams",
                                    value: "\(dashboardData.activeExams)",
                                    icon: "play.circle.fill",
                                    color: .green,
                                    action: { /* Navigate to exams */ }
                                )

                                StatCard(
                                    title: "Pending Validations",
                                    value: "\(dashboardData.pendingReviews)",
                                    icon: "clock.badge.checkmark.fill",
                                    color: .orange,
                                    action: { /* Navigate to exams */ }
                                )

                                StatCard(
                                    title: "Overall Completion",
                                    value: dashboardData.overallCompletion,
                                    icon: "chart.pie.fill",
                                    color: .blue,
                                    subtitle: "Students completed all active exams",
                                    action: { /* Navigate to analytics */ }
                                )
                            }
                            .padding(.horizontal, 20)

                            // Create Exam Button
                            Button(action: {
                                isNavigating = true
                                // Navigate to create exam
                            }) {
                                HStack {
                                    Image(systemName: "plus")
                                        .font(.headline)
                                    Text("Create New Exam")
                                        .font(.headline)
                                        .fontWeight(.semibold)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(Color.blue)
                                .foregroundColor(.white)
                                .cornerRadius(12)
                                .shadow(color: .blue.opacity(0.3), radius: 8, x: 0, y: 4)
                            }
                            .padding(.horizontal, 20)

                            // Exams Table
                            if dashboardData.exams.isEmpty {
                                EmptyStateCard(
                                    title: "No Exams Created",
                                    message: "Create your first exam to get started.",
                                    systemImage: "doc.badge.plus"
                                )
                                .padding(.horizontal, 20)
                                .padding(.top, 20)
                            } else {
                                VStack(alignment: .leading, spacing: 12) {
                                    Text("Exam Overview")
                                        .font(.headline)
                                        .fontWeight(.bold)
                                        .padding(.horizontal, 20)

                                    ForEach(dashboardData.exams) { exam in
                                        FacultyExamRow(exam: exam)
                                            .padding(.horizontal, 20)
                                    }
                                }
                            }
                        }
                        .padding(.vertical, 16)
                        .padding(.bottom, 100)
                    }
                    .refreshable {
                        await loadDashboard()
                    }
                }
            }
            .navigationTitle("Dashboard")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button("Sign Out", role: .destructive) {
                            Task { await authService.signOut() }
                        }
                    } label: {
                        Image(systemName: "person.circle.fill")
                            .font(.title2)
                            .foregroundColor(.blue)
                    }
                }
            }
            .task {
                await loadDashboard()
            }
        }
    }

    private var headerSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Welcome Back, \(dashboardData.facultyName)")
                    .font(.title2)
                    .fontWeight(.bold)

                Text("Here is a summary of your upcoming exams and pending validations for this week.")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()
        }
        .padding(.horizontal, 20)
    }

    private func loadDashboard() async {
        isLoading = true
        defer { isLoading = false }

        let data = await examService.fetchFacultyDashboard()
        await MainActor.run {
            self.dashboardData = data
        }
    }
}

// MARK: - Supporting Views

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    var subtitle: String? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: icon)
                        .font(.title3)
                        .foregroundColor(color)

                    Spacer()
                }

                Text(value)
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.secondary)
                        .textCase(.uppercase)
                        .tracking(0.5)

                    if let subtitle = subtitle {
                        Text(subtitle)
                            .font(.caption2)
                            .foregroundColor(.secondary.opacity(0.7))
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, minHeight: 120, alignment: .leading)
            .background(Color(.systemBackground))
            .cornerRadius(16)
            .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color(.separator).opacity(0.3), lineWidth: 0.5)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct FacultyExamRow: View {
    let exam: DashboardExam

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 16) {
                // Exam Title
                VStack(alignment: .leading, spacing: 4) {
                    Text(exam.title)
                        .font(.headline)
                        .fontWeight(.bold)

                    Text(exam.target)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                // Items
                VStack(alignment: .trailing, spacing: 4) {
                    Text("\(exam.items)")
                        .font(.headline)
                        .fontWeight(.bold)

                    Text("Items")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .frame(width: 60)

                // Status
                StatusBadge(status: exam.status)
                    .frame(width: 100)

                // Due Date
                VStack(alignment: .trailing, spacing: 4) {
                    Text(exam.dueDate)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(.secondary)

                    Text("Due")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .frame(width: 80)

                // Action
                NavigationLink(destination: Text("Exam Detail - \(exam.id)")) {
                    Text(actionLabel)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.blue)
                }
                .frame(width: 90)
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 16)

            Divider()
                .padding(.leading, 16)
        }
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.03), radius: 4, x: 0, y: 1)
    }

    private var actionLabel: String {
        switch exam.status {
        case "Pending": return "Review Questions"
        case "Inactive": return "View Results"
        default: return "Edit Settings"
        }
    }
}

struct StatusBadge: View {
    let status: String

    var body: some View {
        Text(status)
            .font(.system(size: 10))
            .fontWeight(.bold)
            .textCase(.uppercase)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(backgroundColor)
            .foregroundColor(foregroundColor)
            .cornerRadius(8)
    }

    private var backgroundColor: Color {
        switch status {
        case "Active": return .green.opacity(0.15)
        case "Pending": return .orange.opacity(0.15)
        default: return Color(.systemGray5)
        }
    }

    private var foregroundColor: Color {
        switch status {
        case "Active": return .green
        case "Pending": return .orange
        default: return .secondary
        }
    }
}
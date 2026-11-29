import SwiftUI

struct LearnerRoadmapView: View {
    @EnvironmentObject var authService: AuthService
    @EnvironmentObject var examService: ExamService
    @State private var roadmapData: RoadmapData = RoadmapData()
    @State private var isLoading = true

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()

                if isLoading {
                    LoadingView(message: "Loading your roadmap...")
                } else {
                    ScrollView {
                        VStack(spacing: 24) {
                            // Progress Overview
                            ProgressOverviewCard(data: roadmapData.overview)

                            // Milestones
                            VStack(alignment: .leading, spacing: 16) {
                                Text("Milestones")
                                    .font(.headline)
                                    .fontWeight(.bold)
                                    .padding(.horizontal, 20)

                                ForEach(roadmapData.milestones) { milestone in
                                    MilestoneCard(milestone: milestone)
                                        .padding(.horizontal, 20)
                                }
                            }

                            // Upcoming Exams on Roadmap
                            VStack(alignment: .leading, spacing: 16) {
                                Text("Upcoming on Your Path")
                                    .font(.headline)
                                    .fontWeight(.bold)
                                    .padding(.horizontal, 20)

                                ForEach(roadmapData.upcomingExams) { exam in
                                    RoadmapExamCard(exam: exam)
                                        .padding(.horizontal, 20)
                                }
                            }

                            // Recommendations
                            VStack(alignment: .leading, spacing: 16) {
                                Text("Recommended Focus Areas")
                                    .font(.headline)
                                    .fontWeight(.bold)
                                    .padding(.horizontal, 20)

                                ForEach(roadmapData.recommendations) { rec in
                                    RecommendationCard(recommendation: rec)
                                        .padding(.horizontal, 20)
                                }
                            }
                        }
                        .padding(.vertical, 16)
                        .padding(.bottom, 100)
                    }
                    .refreshable {
                        await loadRoadmap()
                    }
                }
            }
            .navigationTitle("Progress Roadmap")
            .navigationBarTitleDisplayMode(.large)
            .task {
                await loadRoadmap()
            }
        }
    }

    private func loadRoadmap() async {
        isLoading = true
        defer { isLoading = false }

        try? await Task.sleep(nanoseconds: 500_000_000)

        await MainActor.run {
            self.roadmapData = RoadmapData(
                overview: RoadmapOverview(
                    overallProgress: 68,
                    examsCompleted: 12,
                    totalExams: 18,
                    averageScore: 82,
                    targetScore: 85,
                    estimatedReadiness: "On Track"
                ),
                milestones: [
                    Milestone(title: "Foundation Complete", description: "Completed all core subject foundations", isCompleted: true, completedDate: Date().addingTimeInterval(-86400*30), icon: "building.columns.fill", color: .blue),
                    Milestone(title: "Intermediate Mastery", description: "Achieved 75%+ in all intermediate exams", isCompleted: true, completedDate: Date().addingTimeInterval(-86400*15), icon: "graduationcap.fill", color: .green),
                    Milestone(title: "Advanced Proficiency", description: "Score 85%+ on advanced simulations", isCompleted: false, completedDate: nil, icon: "star.fill", color: .orange),
                    Milestone(title: "Board Ready", description: "Maintain 90%+ average across all subjects", isCompleted: false, completedDate: nil, icon: "checkmark.seal.fill", color: .purple),
                ],
                upcomingExams: [
                    RoadmapExam(id: "1", title: "Cardiology Advanced", subject: "Cardiology", date: Date().addingTimeInterval(86400*3), status: .upcoming, isMilestone: true),
                    RoadmapExam(id: "2", title: "Neurology Simulation", subject: "Neurology", date: Date().addingTimeInterval(86400*7), status: .available, isMilestone: false),
                    RoadmapExam(id: "3", title: "Pharmacology Comprehensive", subject: "Pharmacology", date: Date().addingTimeInterval(86400*14), status: .upcoming, isMilestone: true),
                    RoadmapExam(id: "4", title: "Full Board Simulation", subject: "Comprehensive", date: Date().addingTimeInterval(86400*30), status: .upcoming, isMilestone: true),
                ],
                recommendations: [
                    Recommendation(id: "1", title: "Strengthen Pathology", description: "Your lowest scoring subject. Focus on cellular pathology and neoplasia.", priority: .high, subject: "Pathology", estimatedHours: 8),
                    Recommendation(id: "2", title: "Review Pharmacology Mechanisms", description: "Good scores but mechanism questions need work. Review receptor pathways.", priority: .medium, subject: "Pharmacology", estimatedHours: 5),
                    Recommendation(id: "3", title: "Practice Time Management", description: "Several exams show time pressure. Practice timed sections.", priority: .high, subject: "General", estimatedHours: 4),
                    Recommendation(id: "4", title: "Anatomy Lab Review", description: "Strong scores - maintain with weekly quick reviews.", priority: .low, subject: "Anatomy", estimatedHours: 2),
                ]
            )
        }
    }
}

// MARK: - Models

struct RoadmapData {
    var overview: RoadmapOverview
    var milestones: [Milestone]
    var upcomingExams: [RoadmapExam]
    var recommendations: [Recommendation]
}

struct RoadmapOverview {
    let overallProgress: Int
    let examsCompleted: Int
    let totalExams: Int
    let averageScore: Int
    let targetScore: Int
    let estimatedReadiness: String
}

struct Milestone: Identifiable {
    let id = UUID()
    let title: String
    let description: String
    let isCompleted: Bool
    let completedDate: Date?
    let icon: String
    let color: Color
}

struct RoadmapExam: Identifiable {
    let id: String
    let title: String
    let subject: String
    let date: Date
    let status: ExamStatus
    let isMilestone: Bool

    enum ExamStatus {
        case upcoming, available, completed
    }
}

struct Recommendation: Identifiable {
    let id: String
    let title: String
    let description: String
    let priority: Priority
    let subject: String
    let estimatedHours: Int

    enum Priority {
        case high, medium, low

        var color: Color {
            switch self {
            case .high: return .red
            case .medium: return .orange
            case .low: return .blue
            }
        }

        var label: String {
            switch self {
            case .high: return "High Priority"
            case .medium: return "Medium Priority"
            case .low: return "Low Priority"
            }
        }
    }
}

// MARK: - Views

struct ProgressOverviewCard: View {
    let data: RoadmapOverview

    var body: some View {
        VStack(spacing: 20) {
            // Circular Progress
            ZStack {
                Circle()
                    .stroke(Color(.systemGray5), lineWidth: 12)
                    .frame(width: 120, height: 120)

                Circle()
                    .trim(from: 0, to: CGFloat(data.overallProgress) / 100)
                    .stroke(
                        AngularGradient(
                            gradient: Gradient(colors: [.blue, .purple, .pink]),
                            center: .center
                        ),
                        style: StrokeStyle(lineWidth: 12, lineCap: .round)
                    )
                    .frame(width: 120, height: 120)
                    .rotationEffect(.degrees(-90))
                    .animation(.easeOut(duration: 1), value: data.overallProgress)

                VStack(spacing: 4) {
                    Text("\(data.overallProgress)%")
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)

                    Text("Overall Progress")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            // Stats Grid
            HStack(spacing: 0) {
                StatItem(value: "\(data.examsCompleted)/\(data.totalExams)", label: "Exams Done")
                Divider().frame(height: 40)
                StatItem(value: "\(data.averageScore)%", label: "Avg Score")
                Divider().frame(height: 40)
                StatItem(value: "\(data.targetScore)%", label: "Target")
                Divider().frame(height: 40)
                StatItem(value: data.estimatedReadiness, label: "Status")
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Color(.systemBackground))
            .cornerRadius(16)
            .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
        }
        .padding(20)
        .background(
            LinearGradient(
                colors: [Color.blue.opacity(0.1), Color.purple.opacity(0.05)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .cornerRadius(20)
        .padding(.horizontal, 20)
    }
}

struct StatItem: View {
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.headline)
                .fontWeight(.bold)
                .foregroundColor(.primary)
                .multilineTextAlignment(.center)

            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }
}

struct MilestoneCard: View {
    let milestone: Milestone

    var body: some View {
        HStack(spacing: 16) {
            // Icon & Connector
            VStack(spacing: 0) {
                ZStack {
                    Circle()
                        .fill(milestone.isCompleted ? milestone.color : Color(.systemGray5))
                        .frame(width: 44, height: 44)

                    Image(systemName: milestone.icon)
                        .font(.title3)
                        .foregroundColor(milestone.isCompleted ? .white : .secondary)
                }

                if !milestone.isCompleted {
                    Rectangle()
                        .fill(Color(.systemGray5))
                        .frame(width: 2, height: 40)
                }
            }

            // Content
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(milestone.title)
                        .font(.headline)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)

                    Spacer()

                    if milestone.isCompleted {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                    }
                }

                Text(milestone.description)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                if let date = milestone.completedDate {
                    Text("Completed \(date.formatted(.dateTime.month(.abbreviated).day().year()))")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.green)
                }
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
    }
}

struct RoadmapExamCard: View {
    let exam: RoadmapExam

    var body: some View {
        HStack(spacing: 16) {
            // Status indicator
            VStack {
                Circle()
                    .fill(statusColor)
                    .frame(width: 12, height: 12)

                if exam.status != .completed {
                    Rectangle()
                        .fill(Color(.systemGray5))
                        .frame(width: 2, height: 40)
                }
            }

            // Content
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(exam.title)
                        .font(.headline)
                        .fontWeight(.bold)

                    if exam.isMilestone {
                        Text("MILESTONE")
                            .font(.system(size: 9))
                            .fontWeight(.bold)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.purple.opacity(0.15))
                            .foregroundColor(.purple)
                            .cornerRadius(4)
                    }

                    Spacer()
                }

                Text(exam.subject)
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                Text(exam.date.formatted(.dateTime.month(.wide).day().year()))
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.blue)
            }

            Spacer()

            // Status badge
            Text(statusText)
                .font(.caption)
                .fontWeight(.bold)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(statusColor.opacity(0.15))
                .foregroundColor(statusColor)
                .cornerRadius(8)
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
    }

    private var statusColor: Color {
        switch exam.status {
        case .upcoming: return .blue
        case .available: return .green
        case .completed: return .gray
        }
    }

    private var statusText: String {
        switch exam.status {
        case .upcoming: return "Upcoming"
        case .available: return "Available Now"
        case .completed: return "Completed"
        }
    }
}

struct RecommendationCard: View {
    let recommendation: Recommendation

    var body: some View {
        HStack(spacing: 16) {
            // Priority indicator
            VStack {
                Circle()
                    .fill(recommendation.priority.color)
                    .frame(width: 10, height: 10)

                Spacer()
            }
            .padding(.top, 4)

            // Content
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(recommendation.title)
                        .font(.headline)
                        .fontWeight(.bold)

                    Spacer()

                    Text(recommendation.priority.label)
                        .font(.caption)
                        .fontWeight(.bold)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(recommendation.priority.color.opacity(0.15))
                        .foregroundColor(recommendation.priority.color)
                        .cornerRadius(6)
                }

                Text(recommendation.description)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 16) {
                    Label(recommendation.subject, systemImage: "book.fill")
                        .font(.caption)
                        .foregroundColor(.blue)

                    Label("~\(recommendation.estimatedHours)h", systemImage: "clock.fill")
                        .font(.caption)
                        .foregroundColor(.orange)

                    Spacer()
                }
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(recommendation.priority.color.opacity(0.2), lineWidth: 1)
        )
    }
}
import SwiftUI
import Charts

struct FacultyAnalyticsView: View {
    @State private var analyticsData: AnalyticsData = AnalyticsData()
    @State private var isLoading = true
    @State private var selectedExam: String? = nil

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()

                if isLoading {
                    LoadingView(message: "Loading analytics...")
                } else {
                    ScrollView {
                        VStack(spacing: 20) {
                            // Exam Selector
                            if analyticsData.examStats.count > 1 {
                                Picker("Select Exam", selection: $selectedExam) {
                                    Text("All Exams").tag(String?.none)
                                    ForEach(analyticsData.examStats) { stat in
                                        Text(stat.examTitle).tag(String?.some(stat.examTitle))
                                    }
                                }
                                .pickerStyle(.menu)
                                .padding(.horizontal, 20)
                            }

                            // Overview Cards
                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                                AnalyticsCard(
                                    title: "Total Students",
                                    value: "\(analyticsData.totalStudents)",
                                    icon: "person.3.fill",
                                    color: .blue
                                )

                                AnalyticsCard(
                                    title: "Avg Score",
                                    value: "\(analyticsData.averageScore)%",
                                    icon: "chart.bar.fill",
                                    color: analyticsData.averageScore >= 75 ? .green : .orange
                                )

                                AnalyticsCard(
                                    title: "Pass Rate",
                                    value: "\(analyticsData.passRate)%",
                                    icon: "checkmark.circle.fill",
                                    color: analyticsData.passRate >= 75 ? .green : .red
                                )

                                AnalyticsCard(
                                    title: "Completion",
                                    value: "\(analyticsData.completionRate)%",
                                    icon: "chart.pie.fill",
                                    color: .purple
                                )
                            }
                            .padding(.horizontal, 20)

                            // Score Distribution
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Score Distribution")
                                    .font(.headline)
                                    .fontWeight(.bold)
                                    .padding(.horizontal, 20)

                                ScoreDistributionChart(data: analyticsData.scoreDistribution)
                                    .frame(height: 250)
                                    .padding(.horizontal, 20)
                                    .padding(.vertical, 16)
                                    .background(Color(.systemBackground))
                                    .cornerRadius(16)
                                    .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
                                    .padding(.horizontal, 20)
                            }

                            // Exam Comparison
                            if analyticsData.examStats.count > 1 {
                                VStack(alignment: .leading, spacing: 12) {
                                    Text("Exam Comparison")
                                        .font(.headline)
                                        .fontWeight(.bold)
                                        .padding(.horizontal, 20)

                                    ExamComparisonChart(data: analyticsData.examStats)
                                        .frame(height: 250)
                                        .padding(.horizontal, 20)
                                        .padding(.vertical, 16)
                                        .background(Color(.systemBackground))
                                        .cornerRadius(16)
                                        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
                                        .padding(.horizontal, 20)
                                }
                            }

                            // Student Performance Table
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Student Performance")
                                    .font(.headline)
                                    .fontWeight(.bold)
                                    .padding(.horizontal, 20)

                                ForEach(analyticsData.studentPerformance.prefix(10)) { student in
                                    StudentPerformanceRow(student: student)
                                        .padding(.horizontal, 20)
                                }

                                if analyticsData.studentPerformance.count > 10 {
                                    NavigationLink(destination: Text("All Students")) {
                                        Text("View All \(analyticsData.studentPerformance.count) Students")
                                            .font(.subheadline)
                                            .fontWeight(.semibold)
                                            .foregroundColor(.blue)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 12)
                                            .background(Color.blue.opacity(0.1))
                                            .cornerRadius(10)
                                    }
                                    .padding(.horizontal, 20)
                                }
                            }

                            // Time Analysis
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Time Analysis")
                                    .font(.headline)
                                    .fontWeight(.bold)
                                    .padding(.horizontal, 20)

                                HStack(spacing: 16) {
                                    TimeAnalysisCard(
                                        title: "Avg Time Spent",
                                        value: analyticsData.avgTimeSpent,
                                        icon: "clock.fill",
                                        color: .blue
                                    )

                                    TimeAnalysisCard(
                                        title: "Fastest Completion",
                                        value: analyticsData.fastestTime,
                                        icon: "hare.fill",
                                        color: .green
                                    )

                                    TimeAnalysisCard(
                                        title: "Slowest Completion",
                                        value: analyticsData.slowestTime,
                                        icon: "tortoise.fill",
                                        color: .orange
                                    )
                                }
                                .padding(.horizontal, 20)
                            }
                        }
                        .padding(.vertical, 16)
                        .padding(.bottom, 100)
                    }
                    .refreshable {
                        await loadAnalytics()
                    }
                }
            }
            .navigationTitle("Analytics")
            .navigationBarTitleDisplayMode(.large)
            .task {
                await loadAnalytics()
            }
        }
    }

    private func loadAnalytics() async {
        isLoading = true
        defer { isLoading = false }

        try? await Task.sleep(nanoseconds: 500_000_000)

        await MainActor.run {
            self.analyticsData = AnalyticsData(
                totalStudents: 156,
                averageScore: 78,
                passRate: 82,
                completionRate: 94,
                scoreDistribution: [
                    ScoreRange(range: "0-49%", count: 3, color: .red),
                    ScoreRange(range: "50-59%", count: 8, color: .orange),
                    ScoreRange(range: "60-69%", count: 15, color: .yellow),
                    ScoreRange(range: "70-79%", count: 42, color: .green.opacity(0.7)),
                    ScoreRange(range: "80-89%", count: 58, color: .green),
                    ScoreRange(range: "90-100%", count: 30, color: .blue),
                ],
                examStats: [
                    ExamStat(examTitle: "Cardiology Mock", avgScore: 82, passRate: 88, studentsAttempted: 145, maxScore: 98, minScore: 52),
                    ExamStat(examTitle: "Neurology Sim", avgScore: 75, passRate: 78, studentsAttempted: 132, maxScore: 95, minScore: 48),
                    ExamStat(examTitle: "Pharmacology Review", avgScore: 80, passRate: 85, studentsAttempted: 128, maxScore: 96, minScore: 55),
                ],
                studentPerformance: [
                    StudentPerformance(id: "1", name: "Sarah Chen", email: "s.chen@university.edu", examsCompleted: 3, avgScore: 92, rank: 1, trend: .up),
                    StudentPerformance(id: "2", name: "Michael Torres", email: "m.torres@university.edu", examsCompleted: 3, avgScore: 89, rank: 2, trend: .stable),
                    StudentPerformance(id: "3", name: "Emily Johnson", email: "e.johnson@university.edu", examsCompleted: 3, avgScore: 87, rank: 3, trend: .up),
                    StudentPerformance(id: "4", name: "David Kim", email: "d.kim@university.edu", examsCompleted: 2, avgScore: 85, rank: 4, trend: .down),
                    StudentPerformance(id: "5", name: "Lisa Wang", email: "l.wang@university.edu", examsCompleted: 3, avgScore: 83, rank: 5, trend: .stable),
                    StudentPerformance(id: "6", name: "James Wilson", email: "j.wilson@university.edu", examsCompleted: 2, avgScore: 79, rank: 6, trend: .up),
                    StudentPerformance(id: "7", name: "Amanda Foster", email: "a.foster@university.edu", examsCompleted: 3, avgScore: 76, rank: 7, trend: .down),
                    StudentPerformance(id: "8", name: "Robert Lee", email: "r.lee@university.edu", examsCompleted: 1, avgScore: 74, rank: 8, trend: .stable),
                    StudentPerformance(id: "9", name: "Jennifer Park", email: "j.park@university.edu", examsCompleted: 2, avgScore: 71, rank: 9, trend: .down),
                    StudentPerformance(id: "10", name: "Christopher Brown", email: "c.brown@university.edu", examsCompleted: 3, avgScore: 68, rank: 10, trend: .down),
                ],
                avgTimeSpent: "42 min",
                fastestTime: "18 min",
                slowestTime: "87 min"
            )
        }
    }
}

// MARK: - Models

struct AnalyticsData {
    var totalStudents: Int = 0
    var averageScore: Int = 0
    var passRate: Int = 0
    var completionRate: Int = 0
    var scoreDistribution: [ScoreRange] = []
    var examStats: [ExamStat] = []
    var studentPerformance: [StudentPerformance] = []
    var avgTimeSpent: String = "0 min"
    var fastestTime: String = "0 min"
    var slowestTime: String = "0 min"
}

struct ScoreRange: Identifiable {
    let id = UUID()
    let range: String
    let count: Int
    let color: Color
}

struct ExamStat: Identifiable {
    let id = UUID()
    let examTitle: String
    let avgScore: Int
    let passRate: Int
    let studentsAttempted: Int
    let maxScore: Int
    let minScore: Int
}

struct StudentPerformance: Identifiable {
    let id: String
    let name: String
    let email: String
    let examsCompleted: Int
    let avgScore: Int
    let rank: Int
    let trend: TrendDirection

    enum TrendDirection {
        case up, down, stable
    }
}

// MARK: - Views

struct AnalyticsCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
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

            Text(title)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)
                .textCase(.uppercase)
                .tracking(0.5)
        }
        .padding(20)
        .frame(maxWidth: .infinity, minHeight: 120, alignment: .leading)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
    }
}

struct ScoreDistributionChart: View {
    let data: [ScoreRange]

    var body: some View {
        Chart(data) { range in
            BarMark(
                x: .value("Range", range.range),
                y: .value("Students", range.count)
            )
            .foregroundStyle(range.color.gradient)
            .cornerRadius(6)
        }
        .chartXAxis {
            AxisMarks { _ in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
                    .foregroundStyle(Color(.separator))
                AxisValueLabel()
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading) { _ in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
                    .foregroundStyle(Color(.separator))
                AxisValueLabel()
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

struct ExamComparisonChart: View {
    let data: [ExamStat]

    var body: some View {
        Chart(data) { stat in
            BarMark(
                x: .value("Exam", stat.examTitle),
                y: .value("Average Score", stat.avgScore)
            )
            .foregroundStyle(
                LinearGradient(
                    colors: [.blue, .purple],
                    startPoint: .bottom,
                    endPoint: .top
                )
            )
            .cornerRadius(6)

            RuleMark(y: .value("Passing", 75))
                .foregroundStyle(.red.opacity(0.5))
                .lineStyle(StrokeStyle(lineWidth: 2, dash: [5, 5]))
                .annotation(position: .top, alignment: .leading) {
                    Text("Passing (75%)")
                        .font(.caption2)
                        .foregroundColor(.red)
                }
        }
        .chartYScale(domain: [0, 100])
        .chartXAxis {
            AxisMarks { _ in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
                    .foregroundStyle(Color(.separator))
                AxisValueLabel()
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: [0, 25, 50, 75, 100]) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
                    .foregroundStyle(Color(.separator))
                AxisValueLabel {
                    Text("\(value.as(Int.self) ?? 0)%")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

struct StudentPerformanceRow: View {
    let student: StudentPerformance

    var body: some View {
        HStack(spacing: 12) {
            // Rank
            Text("#\(student.rank)")
                .font(.title3)
                .fontWeight(.bold)
                .foregroundColor(rankColor)
                .frame(width: 40)

            // Name & Email
            VStack(alignment: .leading, spacing: 2) {
                Text(student.name)
                    .font(.subheadline)
                    .fontWeight(.semibold)

                Text(student.email)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            // Stats
            VStack(alignment: .trailing, spacing: 4) {
                Text("\(student.avgScore)%")
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(student.avgScore >= 75 ? .green : .red)

                HStack(spacing: 4) {
                    Image(systemName: student.trend == .up ? "arrow.up.right" : student.trend == .down ? "arrow.down.right" : "arrow.right")
                        .font(.caption)
                        .foregroundColor(student.trend == .up ? .green : student.trend == .down ? .red : .gray)

                    Text("\(student.examsCompleted) exams")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(.vertical, 8)
    }

    private var rankColor: Color {
        switch student.rank {
        case 1: return .yellow
        case 2: return .gray
        case 3: return .orange
        default: return .secondary
        }
    }
}

struct TimeAnalysisCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundColor(color)

                Spacer()
            }

            Text(value)
                .font(.title2)
                .fontWeight(.bold)

            Text(title)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)
                .textCase(.uppercase)
                .tracking(0.5)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 1)
    }
}
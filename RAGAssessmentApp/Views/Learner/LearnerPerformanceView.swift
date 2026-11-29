import SwiftUI
import Charts

struct LearnerPerformanceView: View {
    @EnvironmentObject var authService: AuthService
    @EnvironmentObject var examService: ExamService
    @State private var performanceData: PerformanceData = PerformanceData()
    @State private var isLoading = true
    @State private var selectedTimeRange: TimeRange = .all

    enum TimeRange: String, CaseIterable {
        case week = "7D"
        case month = "30D"
        case quarter = "90D"
        case all = "All"
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()

                if isLoading {
                    LoadingView(message: "Loading performance data...")
                } else {
                    ScrollView {
                        VStack(spacing: 20) {
                            // Time Range Selector
                            Picker("Time Range", selection: $selectedTimeRange) {
                                ForEach(TimeRange.allCases, id: \.self) { range in
                                    Text(range.rawValue).tag(range)
                                }
                            }
                            .pickerStyle(.segmented)
                            .padding(.horizontal, 20)

                            // Summary Cards
                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                                PerformanceMetricCard(
                                    title: "Overall Average",
                                    value: "\(performanceData.overallAverage)%",
                                    subtitle: "Across \(performanceData.completedExams) exams",
                                    icon: "chart.line.uptrend.xyaxis",
                                    color: performanceData.overallAverage >= 75 ? .green : .blue,
                                    trend: performanceData.trend
                                )

                                PerformanceMetricCard(
                                    title: "Passing Rate",
                                    value: "\(performanceData.passingRate)%",
                                    subtitle: "\(performanceData.passedExams) of \(performanceData.completedExams) passed",
                                    icon: "checkmark.circle.fill",
                                    color: performanceData.passingRate >= 75 ? .green : .orange,
                                    trend: .stable
                                )

                                PerformanceMetricCard(
                                    title: "Best Score",
                                    value: "\(performanceData.bestScore)%",
                                    subtitle: performanceData.bestExamTitle,
                                    icon: "star.fill",
                                    color: .yellow,
                                    trend: .up
                                )

                                PerformanceMetricCard(
                                    title: "Study Streak",
                                    value: "\(performanceData.studyStreak) days",
                                    subtitle: "Consecutive active days",
                                    icon: "flame.fill",
                                    color: .orange,
                                    trend: .stable
                                )
                            }
                            .padding(.horizontal, 20)

                            // Score Trend Chart
                            if !performanceData.scoreHistory.isEmpty {
                                ScoreTrendChart(data: performanceData.scoreHistory)
                                    .frame(height: 250)
                                    .padding(.horizontal, 20)
                            }

                            // Exam Breakdown
                            VStack(alignment: .leading, spacing: 16) {
                                Text("Exam Breakdown")
                                    .font(.headline)
                                    .fontWeight(.bold)
                                    .padding(.horizontal, 20)

                                ForEach(performanceData.examBreakdown) { item in
                                    ExamBreakdownRow(item: item)
                                        .padding(.horizontal, 20)
                                }
                            }

                            // Subject Performance
                            if !performanceData.subjectPerformance.isEmpty {
                                VStack(alignment: .leading, spacing: 16) {
                                    Text("By Subject")
                                        .font(.headline)
                                        .fontWeight(.bold)
                                        .padding(.horizontal, 20)

                                    ForEach(performanceData.subjectPerformance) { subject in
                                        SubjectPerformanceRow(subject: subject)
                                            .padding(.horizontal, 20)
                                    }
                                }
                            }
                        }
                        .padding(.vertical, 16)
                        .padding(.bottom, 100)
                    }
                    .refreshable {
                        await loadPerformance()
                    }
                }
            }
            .navigationTitle("Performance")
            .navigationBarTitleDisplayMode(.large)
            .task {
                await loadPerformance()
            }
        }
    }

    private func loadPerformance() async {
        isLoading = true
        defer { isLoading = false }

        // Simulated data - in real app, fetch from Supabase
        try? await Task.sleep(nanoseconds: 500_000_000)

        await MainActor.run {
            self.performanceData = PerformanceData(
                overallAverage: 82,
                completedExams: 12,
                passingRate: 83,
                passedExams: 10,
                bestScore: 95,
                bestExamTitle: "Cardiology Mock",
                studyStreak: 14,
                trend: .up,
                scoreHistory: [
                    ScorePoint(date: Date().addingTimeInterval(-86400*30), score: 65),
                    ScorePoint(date: Date().addingTimeInterval(-86400*25), score: 70),
                    ScorePoint(date: Date().addingTimeInterval(-86400*20), score: 72),
                    ScorePoint(date: Date().addingTimeInterval(-86400*15), score: 78),
                    ScorePoint(date: Date().addingTimeInterval(-86400*10), score: 80),
                    ScorePoint(date: Date().addingTimeInterval(-86400*5), score: 83),
                    ScorePoint(date: Date(), score: 82)
                ],
                examBreakdown: [
                    ExamBreakdownItem(id: "1", title: "Cardiology Mock", subject: "Cardiology", score: 95, passingScore: 75, date: Date().addingTimeInterval(-86400*5), attempts: 1, maxAttempts: 3),
                    ExamBreakdownItem(id: "2", title: "Neurology Simulation", subject: "Neurology", score: 78, passingScore: 75, date: Date().addingTimeInterval(-86400*10), attempts: 2, maxAttempts: 3),
                    ExamBreakdownItem(id: "3", title: "Pharmacology Review", subject: "Pharmacology", score: 88, passingScore: 75, date: Date().addingTimeInterval(-86400*15), attempts: 1, maxAttempts: 2),
                    ExamBreakdownItem(id: "4", title: "Pathology Comprehensive", subject: "Pathology", score: 72, passingScore: 75, date: Date().addingTimeInterval(-86400*20), attempts: 3, maxAttempts: 3),
                    ExamBreakdownItem(id: "5", title: "Anatomy Basics", subject: "Anatomy", score: 81, passingScore: 75, date: Date().addingTimeInterval(-86400*25), attempts: 1, maxAttempts: 2),
                    ExamBreakdownItem(id: "6", title: "Physiology Advanced", subject: "Physiology", score: 76, passingScore: 75, date: Date().addingTimeInterval(-86400*30), attempts: 2, maxAttempts: 3),
                ],
                subjectPerformance: [
                    SubjectPerformance(subject: "Cardiology", average: 95, examsCount: 2, color: .red),
                    SubjectPerformance(subject: "Neurology", average: 78, examsCount: 1, color: .purple),
                    SubjectPerformance(subject: "Pharmacology", average: 88, examsCount: 1, color: .blue),
                    SubjectPerformance(subject: "Pathology", average: 72, examsCount: 1, color: .orange),
                    SubjectPerformance(subject: "Anatomy", average: 81, examsCount: 1, color: .green),
                    SubjectPerformance(subject: "Physiology", average: 76, examsCount: 1, color: .teal),
                ]
            )
        }
    }
}

// MARK: - Supporting Models

struct PerformanceData {
    var overallAverage: Int = 0
    var completedExams: Int = 0
    var passingRate: Int = 0
    var passedExams: Int = 0
    var bestScore: Int = 0
    var bestExamTitle: String = ""
    var studyStreak: Int = 0
    var trend: TrendDirection = .stable
    var scoreHistory: [ScorePoint] = []
    var examBreakdown: [ExamBreakdownItem] = []
    var subjectPerformance: [SubjectPerformance] = []
}

enum TrendDirection {
    case up, down, stable

    var icon: String {
        switch self {
        case .up: return "arrow.up.right"
        case .down: return "arrow.down.right"
        case .stable: return "arrow.right"
        }
    }

    var color: Color {
        switch self {
        case .up: return .green
        case .down: return .red
        case .stable: return .gray
        }
    }
}

struct ScorePoint: Identifiable {
    let id = UUID()
    let date: Date
    let score: Int
}

struct ExamBreakdownItem: Identifiable {
    let id: String
    let title: String
    let subject: String
    let score: Int
    let passingScore: Int
    let date: Date
    let attempts: Int
    let maxAttempts: Int
}

struct SubjectPerformance: Identifiable {
    let id = UUID()
    let subject: String
    let average: Int
    let examsCount: Int
    let color: Color
}

// MARK: - Supporting Views

struct PerformanceMetricCard: View {
    let title: String
    let value: String
    let subtitle: String
    let icon: String
    let color: Color
    let trend: TrendDirection

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundColor(color)

                Spacer()

                Image(systemName: trend.icon)
                    .font(.caption)
                    .foregroundColor(trend.color)
            }

            Text(value)
                .font(.title)
                .fontWeight(.bold)
                .foregroundColor(.primary)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.secondary)

                Text(subtitle)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.secondary.opacity(0.7))
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
    }
}

struct ScoreTrendChart: View {
    let data: [ScorePoint]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Score Trend")
                .font(.headline)
                .fontWeight(.bold)

            Chart(data) { point in
                LineMark(
                    x: .value("Date", point.date),
                    y: .value("Score", point.score)
                )
                .foregroundStyle(.blue)
                .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                .interpolationMethod(.catmullRom)

                AreaMark(
                    x: .value("Date", point.date),
                    y: .value("Score", point.score)
                )
                .foregroundStyle(
                    LinearGradient(
                        colors: [.blue.opacity(0.3), .blue.opacity(0.0)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .interpolationMethod(.catmullRom)

                PointMark(
                    x: .value("Date", point.date),
                    y: .value("Score", point.score)
                )
                .foregroundStyle(.blue)
                .symbolSize(60)
            }
            .chartYScale(domain: [0, 100])
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: 3)) { _ in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
                        .foregroundStyle(Color(.separator))
                    AxisValueLabel(format: .dateTime.month(.abbreviated).day())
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
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
    }
}

struct ExamBreakdownRow: View {
    let item: ExamBreakdownItem

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.title)
                        .font(.headline)
                        .fontWeight(.bold)

                    Text(item.subject)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text("\(item.score)%")
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundColor(item.score >= item.passingScore ? .green : .red)

                    Text("Passing: \(item.passingScore)%")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            HStack(spacing: 16) {
                Label("\(item.attempts)/\(item.maxAttempts) attempts", systemImage: "repeat")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Label(item.date.formatted(.dateTime.month(.abbreviated).day().year()), systemImage: "calendar")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()

                if item.score >= item.passingScore {
                    Label("Passed", systemImage: "checkmark.circle.fill")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.green)
                } else {
                    Label("Failed", systemImage: "xmark.circle.fill")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.red)
                }
            }

            Divider()
        }
        .padding(.vertical, 4)
    }
}

struct SubjectPerformanceRow: View {
    let subject: SubjectPerformance

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Circle()
                    .fill(subject.color)
                    .frame(width: 10, height: 10)

                Text(subject.subject)
                    .font(.subheadline)
                    .fontWeight(.semibold)

                Spacer()

                Text("\(subject.average)% avg")
                    .font(.subheadline)
                    .fontWeight(.bold)
                    .foregroundColor(subject.average >= 75 ? .green : .primary)

                Text("(\(subject.examsCount) exam\(subject.examsCount == 1 ? "" : "s"))")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            // Progress bar
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color(.systemGray5))
                        .frame(height: 8)

                    RoundedRectangle(cornerRadius: 4)
                        .fill(subject.color)
                        .frame(width: geometry.size.width * CGFloat(subject.average) / 100, height: 8)
                }
            }
            .frame(height: 8)
        }
        .padding(.vertical, 8)
    }
}
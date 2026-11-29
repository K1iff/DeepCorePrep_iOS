import SwiftUI

struct LearnerExamsView: View {
    @EnvironmentObject var examService: ExamService
    @State private var scheduleData: LearnerScheduleData = LearnerScheduleData()
    @State private var isLoading = true
    @State private var selectedFilter: ExamFilter = .all

    enum ExamFilter: String, CaseIterable {
        case all = "All"
        case upcoming = "Upcoming"
        case available = "Available"
        case completed = "Completed"
        case closed = "Closed"
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()

                if isLoading {
                    LoadingView(message: "Loading exams...")
                } else {
                    VStack(spacing: 0) {
                        // Filter Picker
                        Picker("Filter", selection: $selectedFilter) {
                            ForEach(ExamFilter.allCases, id: \.self) { filter in
                                Text(filter.rawValue).tag(filter)
                            }
                        }
                        .pickerStyle(.segmented)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .background(Color(.systemGroupedBackground))

                        // Exams List
                        ScrollView {
                            LazyVStack(spacing: 12) {
                                if filteredExams.isEmpty {
                                    EmptyStateCard(
                                        title: "No Exams",
                                        message: filteredMessage,
                                        systemImage: "doc.text.magnifyingglass"
                                    )
                                    .padding(.horizontal, 20)
                                    .padding(.top, 40)
                                } else {
                                    ForEach(filteredExams) { exam in
                                        ExamDetailRow(exam: exam)
                                            .padding(.horizontal, 20)
                                    }
                                }
                            }
                            .padding(.bottom, 100)
                        }
                        .refreshable {
                            await loadExams()
                        }
                    }
                }
            }
            .navigationTitle("Scheduled Mock Exams")
            .navigationBarTitleDisplayMode(.large)
            .task {
                await loadExams()
            }
        }
    }

    private var filteredExams: [ScheduleItem] {
        switch selectedFilter {
        case .all:
            return scheduleData.schedule
        case .upcoming:
            return scheduleData.schedule.filter { $0.status == "Upcoming" }
        case .available:
            return scheduleData.schedule.filter { ["Available", "Retake Available"].contains($0.status) }
        case .completed:
            return scheduleData.schedule.filter { $0.status == "Completed" }
        case .closed:
            return scheduleData.schedule.filter { $0.status == "Closed" }
        }
    }

    private var filteredMessage: String {
        switch selectedFilter {
        case .all: return "No exams scheduled at this time."
        case .upcoming: return "No upcoming exams."
        case .available: return "No exams available to take right now."
        case .completed: return "No completed exams yet."
        case .closed: return "No closed exams."
        }
    }

    private func loadExams() async {
        isLoading = true
        defer { isLoading = false }

        let data = await examService.fetchLearnerSchedule()
        await MainActor.run {
            self.scheduleData = data
        }
    }
}

struct ExamDetailRow: View {
    let exam: ScheduleItem

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(exam.task)
                        .font(.headline)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)

                    Text("\(exam.day), \(exam.date) at \(exam.time)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                StatusBadge(status: exam.status)
            }

            // References
            if !exam.references.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(exam.references, id: \.self) { ref in
                            Text(ref)
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundColor(.primary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color(.systemGray6))
                                .cornerRadius(8)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(Color(.separator), lineWidth: 0.5)
                                )
                                .lineLimit(1)
                        }
                    }
                }
            }

            // Score info if completed
            if exam.status == "Completed" || exam.status == "Closed" {
                HStack(spacing: 16) {
                    if let highestScore = exam.highestScore {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Highest Score")
                                .font(.caption)
                                .fontWeight(.medium)
                                .foregroundColor(.secondary)
                            Text("\(highestScore)%")
                                .font(.title3)
                                .fontWeight(.bold)
                                .foregroundColor(highestScore >= exam.passingScore ? .green : .red)
                        }
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Passing Target")
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(.secondary)
                        Text("\(exam.passingScore)%")
                            .font(.title3)
                            .fontWeight(.bold)
                            .foregroundColor(.blue)
                    }

                    if let goalMet = exam.goalMet {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Goal")
                                .font(.caption)
                                .fontWeight(.medium)
                                .foregroundColor(.secondary)
                            HStack(spacing: 4) {
                                Image(systemName: goalMet ? "checkmark.circle.fill" : "xmark.circle.fill")
                                    .foregroundColor(goalMet ? .green : .red)
                                Text(goalMet ? "Met" : "Not Met")
                                    .font(.title3)
                                    .fontWeight(.bold)
                                    .foregroundColor(goalMet ? .green : .red)
                            }
                        }
                    }

                    Spacer()
                }
            }

            Divider()
        }
        .padding(.vertical, 4)
    }
}
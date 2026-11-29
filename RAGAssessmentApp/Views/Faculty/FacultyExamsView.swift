import SwiftUI

struct FacultyExamsView: View {
    @EnvironmentObject var examService: ExamService
    @State private var exams: [Exam] = []
    @State private var isLoading = true
    @State private var showCreateExam = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()

                if isLoading {
                    LoadingView(message: "Loading exams...")
                } else {
                    List {
                        if exams.isEmpty {
                            ContentUnavailableView(
                                "No Exams",
                                systemImage: "doc.text.magnifyingglass",
                                description: Text("Create your first exam to get started.")
                            )
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                        } else {
                            ForEach(exams) { exam in
                                NavigationLink(destination: FacultyExamDetailView(exam: exam)) {
                                    FacultyExamListRow(exam: exam)
                                }
                                .listRowBackground(Color.clear)
                                .listRowSeparator(.hidden)
                                .listRowInsets(EdgeInsets(top: 8, leading: 20, bottom: 8, trailing: 20))
                            }
                        }
                    }
                    .listStyle(.plain)
                    .refreshable {
                        await loadExams()
                    }
                }
            }
            .navigationTitle("Exams")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showCreateExam = true }) {
                        Image(systemName: "plus")
                            .font(.headline)
                    }
                }
            }
            .sheet(isPresented: $showCreateExam) {
                CreateExamView()
            }
            .task {
                await loadExams()
            }
        }
    }

    private func loadExams() async {
        isLoading = true
        defer { isLoading = false }

        try? await Task.sleep(nanoseconds: 500_000_000)

        await MainActor.run {
            self.exams = [
                Exam(id: "1", title: "Cardiology Mock Exam", subject: "Cardiology", scheduleStart: Date().addingTimeInterval(86400*7), scheduleEnd: Date().addingTimeInterval(86400*14), timeLimitMinutes: 120, maxAttempts: 3, gradingLogic: "highest", globalStatus: "Active", closeAfterDeadline: true, isVisible: true, passingScore: 75, passingPercentage: 75, references: ["Braunwald's Heart Disease", "ACC Guidelines"], cohortId: "cohort-1", cohortName: "Fall 2024 Cohort", cohortStatus: "Active", createdBy: "user-1"),
                Exam(id: "2", title: "Neurology Simulation", subject: "Neurology", scheduleStart: Date().addingTimeInterval(86400*14), scheduleEnd: Date().addingTimeInterval(86400*21), timeLimitMinutes: 90, maxAttempts: 2, gradingLogic: "latest", globalStatus: "Pending", closeAfterDeadline: true, isVisible: true, passingScore: 75, passingPercentage: 75, references: ["Adams & Victor's Neurology"], cohortId: "cohort-1", cohortName: "Fall 2024 Cohort", cohortStatus: "Active", createdBy: "user-1"),
                Exam(id: "3", title: "Pharmacology Review", subject: "Pharmacology", scheduleStart: Date().addingTimeInterval(-86400*30), scheduleEnd: Date().addingTimeInterval(-86400*23), timeLimitMinutes: 60, maxAttempts: 3, gradingLogic: "average", globalStatus: "Inactive", closeAfterDeadline: true, isVisible: true, passingScore: 75, passingPercentage: 75, references: ["Goodman & Gilman"], cohortId: "cohort-1", cohortName: "Fall 2024 Cohort", cohortStatus: "Active", createdBy: "user-1"),
            ]
        }
    }
}

struct FacultyExamListRow: View {
    let exam: Exam

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(exam.title)
                        .font(.headline)
                        .fontWeight(.bold)

                    Text(exam.subject)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                Spacer()

                StatusBadge(status: exam.globalStatus)
            }

            HStack(spacing: 16) {
                Label("\(exam.timeLimitMinutes) min", systemImage: "clock")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Label("\(exam.maxAttempts) attempts", systemImage: "repeat")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Label(exam.formattedStartDate, systemImage: "calendar")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()
            }

            if let refs = exam.references, !refs.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(refs.prefix(3), id: \.self) { ref in
                            Text(ref)
                                .font(.caption)
                                .fontWeight(.medium)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color(.systemGray6))
                                .cornerRadius(6)
                                .lineLimit(1)
                        }
                        if refs.count > 3 {
                            Text("+\(refs.count - 3) more")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.03), radius: 4, x: 0, y: 1)
    }
}

struct FacultyExamDetailView: View {
    let exam: Exam
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Header
                    VStack(alignment: .leading, spacing: 8) {
                        Text(exam.title)
                            .font(.title)
                            .fontWeight(.bold)

                        Text(exam.subject)
                            .font(.headline)
                            .foregroundColor(.secondary)
                    }
                    .padding(.horizontal, 20)

                    // Status & Stats
                    HStack(spacing: 12) {
                        StatusBadge(status: exam.globalStatus)
                        StatPill(value: "\(exam.timeLimitMinutes) min", label: "Duration")
                        StatPill(value: "\(exam.maxAttempts) attempts", label: "Max Attempts")
                        StatPill(value: "\(exam.targetPercentage)%", label: "Passing")
                    }
                    .padding(.horizontal, 20)

                    // Schedule
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Schedule")
                            .font(.headline)
                            .fontWeight(.bold)

                        ScheduleRow(label: "Opens", value: exam.formattedStartDate)
                        if let endDate = exam.formattedEndDate {
                            ScheduleRow(label: "Closes", value: endDate)
                        }
                        ScheduleRow(label: "Time Limit", value: "\(exam.timeLimitMinutes) minutes")
                        ScheduleRow(label: "Grading", value: exam.gradingLogic.capitalized)
                    }
                    .padding(.horizontal, 20)

                    // References
                    if let refs = exam.references, !refs.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Required References")
                                .font(.headline)
                                .fontWeight(.bold)

                            ForEach(refs, id: \.self) { ref in
                                HStack {
                                    Image(systemName: "book.fill")
                                        .foregroundColor(.blue)
                                    Text(ref)
                                        .font(.subheadline)
                                    Spacer()
                                }
                                .padding(.vertical, 4)
                            }
                        }
                        .padding(.horizontal, 20)
                    }

                    // Actions
                    VStack(spacing: 12) {
                        NavigationLink(destination: Text("Edit Exam")) {
                            Text("Edit Exam Settings")
                                .font(.headline)
                                .fontWeight(.semibold)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(Color.blue)
                                .foregroundColor(.white)
                                .cornerRadius(12)
                        }

                        NavigationLink(destination: Text("Review Questions")) {
                            Text("Review Questions")
                                .font(.headline)
                                .fontWeight(.semibold)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(Color(.systemGray6))
                                .foregroundColor(.primary)
                                .cornerRadius(12)
                        }

                        NavigationLink(destination: Text("View Results")) {
                            Text("View Results")
                                .font(.headline)
                                .fontWeight(.semibold)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(Color(.systemGray6))
                                .foregroundColor(.primary)
                                .cornerRadius(12)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                }
                .padding(.vertical, 20)
            }
            .navigationTitle("Exam Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

struct StatPill: View {
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.subheadline)
                .fontWeight(.bold)
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color(.systemGray6))
        .cornerRadius(8)
    }
}

struct ScheduleRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .font(.subheadline)
                .fontWeight(.semibold)
        }
        .padding(.vertical, 4)
    }
}

struct CreateExamView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var subject = ""
    @State private var startDate = Date().addingTimeInterval(86400*7)
    @State private var endDate = Date().addingTimeInterval(86400*14)
    @State private var timeLimit = 60
    @State private var maxAttempts = 3
    @State private var passingScore = 75
    @State private var references = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Basic Information") {
                    TextField("Exam Title", text: $title)
                    TextField("Subject", text: $subject)
                }

                Section("Schedule") {
                    DatePicker("Opens", selection: $startDate)
                    DatePicker("Closes", selection: $endDate)
                    Stepper("Time Limit: \(timeLimit) minutes", value: $timeLimit, in: 15...300, step: 15)
                }

                Section("Settings") {
                    Stepper("Max Attempts: \(maxAttempts)", value: $maxAttempts, in: 1...10)
                    Stepper("Passing Score: \(passingScore)%", value: $passingScore, in: 50...100)
                }

                Section("References (comma-separated)") {
                    TextField("e.g. Braunwald's, ACC Guidelines", text: $references, axis: .vertical)
                        .lineLimit(3...6)
                }
            }
            .navigationTitle("Create Exam")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Create") {
                        // Create exam
                        dismiss()
                    }
                    .disabled(title.isEmpty || subject.isEmpty)
                }
            }
        }
    }
}
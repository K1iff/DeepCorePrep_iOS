import Foundation
import Supabase

@MainActor
class ExamService: ObservableObject {
    static let shared = ExamService()

    @Published var exams: [Exam] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let supabase = SupabaseManager.shared.client
    private let authService = AuthService.shared

    private init() {}

    // MARK: - Faculty Dashboard

    func fetchFacultyDashboard() async -> FacultyDashboardData {
        isLoading = true
        defer { isLoading = false }

        guard let userId = authService.currentUser?.id else { return FacultyDashboardData() }

        do {
            async let profileResponse = supabase
                .from("Users")
                .select("name")
                .eq("user_id", value: userId)
                .single()
                .execute()

            async let examsResponse = supabase
                .from("Exams")
                .select("""
                    exam_id, exam_title, exam_subject, schedule_start,
                    global_status, references, created_by,
                    "Mock Exam Items" ( exam_session_id )
                """)
                .order("schedule_start", ascending: false)
                .execute()

            async let cohortsResponse = supabase
                .from("Cohort_Teachers")
                .select("""
                    Cohorts (
                        cohort_id, cohort_name, status,
                        Users (
                            role_id, user_id,
                            "Student Attempts" ( exam_id, cohort_id )
                        )
                    )
                """)
                .eq("teacher_id", value: userId)
                .execute()

            let (profile, exams, cohorts) = try await (profileResponse, examsResponse, cohortsResponse)

            // Process profile
            let facultyName = (try? profile.value["name"] as? String)?.split(separator: " ").first.map(String.init) ?? "Instructor"

            // Process exams
            var formattedExams: [DashboardExam] = []
            var activeCount = 0
            var pendingCount = 0
            var activeExamIds: [String] = []

            if let examsData = try? exams.value as? [[String: Any]] {
                for exam in examsData {
                    let scheduleStart = (exam["schedule_start"] as? String).flatMap { ISO8601DateFormatter().date(from: $0) } ?? Date()
                    let status = exam["global_status"] as? String ?? "Pending"
                    let items = (exam["Mock Exam Items"] as? [[String: Any]])?.count ?? 0

                    if status == "Active" {
                        activeCount += 1
                        activeExamIds.append(exam["exam_id"] as? String ?? "")
                    }
                    if status == "Pending" { pendingCount += 1 }

                    formattedExams.append(DashboardExam(
                        id: exam["exam_id"] as? String ?? "",
                        title: exam["exam_title"] as? String ?? "",
                        target: exam["exam_subject"] as? String ?? "Comprehensive",
                        items: items,
                        status: status,
                        dueDate: formatDate(scheduleStart)
                    ))
                }
            }

            // Calculate completion percentage
            var completionText = "N/A"

            if let cohortsData = try? cohorts.value as? [[String: Any]], !activeExamIds.isEmpty {
                var allStudents: [StudentWithAttempts] = []

                for record in cohortsData {
                    if let cohort = record["Cohorts"] as? [String: Any],
                       let users = cohort["Users"] as? [[String: Any]] {
                        for user in users {
                            if (user["role_id"] as? Int) == 1 {
                                let attempts = user["Student Attempts"] as? [[String: Any]] ?? []
                                let studentExamIds = attempts.compactMap { $0["exam_id"] as? String }
                                allStudents.append(StudentWithAttempts(
                                    id: user["user_id"] as? String ?? "",
                                    examIds: studentExamIds
                                ))
                            }
                        }
                    }
                }

                if !allStudents.isEmpty {
                    let completedAllCount = allStudents.filter { student in
                        activeExamIds.allSatisfy { student.examIds.contains($0) }
                    }.count

                    completionText = "\(Int(round(Double(completedAllCount) / Double(allStudents.count) * 100)))%"
                } else {
                    completionText = "0%"
                }
            } else if activeExamIds.isEmpty {
                completionText = "100%"
            }

            self.exams = formattedExams.map { exam in
                Exam(
                    id: exam.id,
                    title: exam.title,
                    subject: exam.target,
                    scheduleStart: ISO8601DateFormatter().date(from: exam.dueDate) ?? Date(),
                    scheduleEnd: nil,
                    timeLimitMinutes: 60,
                    maxAttempts: 1,
                    gradingLogic: "highest",
                    globalStatus: exam.status,
                    closeAfterDeadline: false,
                    isVisible: true,
                    passingScore: nil,
                    passingPercentage: nil,
                    references: nil,
                    cohortId: nil,
                    cohortName: nil,
                    cohortStatus: nil,
                    createdBy: nil
                )
            }

            return FacultyDashboardData(
                facultyName: facultyName,
                exams: formattedExams,
                totalExams: formattedExams.count,
                activeExams: activeCount,
                pendingReviews: pendingCount,
                overallCompletion: completionText
            )

        } catch {
            errorMessage = error.localizedDescription
            return FacultyDashboardData()
        }
    }

    // MARK: - Learner Schedule

    func fetchLearnerSchedule() async -> LearnerScheduleData {
        isLoading = true
        defer { isLoading = false }

        guard let userId = authService.currentUser?.id else { return LearnerScheduleData() }

        do {
            // 1. Get student's cohort
            let userResponse = try await supabase
                .from("Users")
                .select("cohort_id, Cohorts ( cohort_name, status )")
                .eq("user_id", value: userId)
                .single()
                .execute()

            guard let userData = try? userResponse.value as? [String: Any],
                  let cohortId = userData["cohort_id"] as? String else {
                return LearnerScheduleData()
            }

            let rawCohort = userData["Cohorts"] as? [String: Any]
            let cohortName = rawCohort?["cohort_name"] as? String ?? "Assigned Review Batch"
            let cohortStatus = (rawCohort?["status"] as? String ?? "Active")

            // 2. Get exam IDs for this cohort
            let cohortExamsResponse = try await supabase
                .from("Exam_Cohorts")
                .select("exam_id")
                .eq("cohort_id", value: cohortId)
                .execute()

            let examIds = (try? cohortExamsResponse.value as? [[String: Any]])?.compactMap { $0["exam_id"] as? String } ?? []

            guard !examIds.isEmpty else {
                return LearnerScheduleData(cohortName: cohortName, cohortStatus: cohortStatus)
            }

            // 3. Calculate standing
            let standing = await calculateStanding(userId: userId, cohortId: cohortId)

            // 4. Fetch exams
            let examsResponse = try await supabase
                .from("Exams")
                .select("""
                    exam_id, exam_title, schedule_start, schedule_end,
                    references, max_attempts, close_after_deadline,
                    global_status, passing_score, passing_percentage,
                    "Student Attempts" ( attempt_id, final_score, student_id, cohort_id )
                """)
                .in("exam_id", value: examIds)
                .eq("is_visible", value: true)
                .neq("global_status", value: "Draft")
                .neq("global_status", value: "Pending")
                .order("schedule_start", ascending: true)
                .execute()

            var schedule: [ScheduleItem] = []

            if let examsData = try? examsResponse.value as? [[String: Any]] {
                for exam in examsData {
                    let examDate = (exam["schedule_start"] as? String).flatMap { ISO8601DateFormatter().date(from: $0) } ?? Date()
                    let examEndDate = (exam["schedule_end"] as? String).flatMap { ISO8601DateFormatter().date(from: $0) }
                    let now = Date()

                    let attempts = (exam["Student Attempts"] as? [[String: Any]])?.filter {
                        ($0["student_id"] as? String) == userId &&
                        ($0["cohort_id"] as? String) == cohortId
                    } ?? []

                    let attemptCount = attempts.count
                    let maxAttempts = exam["max_attempts"] as? Int ?? 1
                    let targetPercentage = (exam["passing_percentage"] as? Int) ?? (exam["passing_score"] as? Int) ?? 75

                    var highestScore: Int? = nil
                    if attemptCount > 0 {
                        let scores = attempts.compactMap { $0["final_score"] as? Int }
                        if !scores.isEmpty { highestScore = scores.max() }
                    }

                    // Determine status
                    var currentStatus = "Upcoming"

                    if cohortStatus == "Archived" {
                        currentStatus = attemptCount > 0 ? "Completed" : "Closed"
                    } else if attemptCount >= maxAttempts {
                        currentStatus = "Completed"
                    } else if exam["global_status"] as? String == "Inactive" ||
                              (exam["close_after_deadline"] as? Bool == true && examEndDate != nil && now > examEndDate!) {
                        currentStatus = "Closed"
                    } else if now >= examDate {
                        if exam["global_status"] as? String == "Active" {
                            currentStatus = attemptCount > 0 ? "Retake Available" : "Available"
                        } else {
                            currentStatus = "Awaiting Teacher Activation"
                        }
                    }

                    var goalMet: Bool? = nil
                    if currentStatus == "Completed" {
                        goalMet = highestScore != nil && highestScore! >= targetPercentage
                    } else if currentStatus == "Closed" {
                        goalMet = highestScore != nil ? highestScore! >= targetPercentage : false
                    }

                    var parsedRefs = ["Standard Syllabus Guide"]
                    if let refs = exam["references"] as? [String], !refs.isEmpty {
                        parsedRefs = refs
                    }

                    schedule.append(ScheduleItem(
                        id: exam["exam_id"] as? String ?? "",
                        task: exam["exam_title"] as? String ?? "",
                        day: formatDayOfWeek(examDate),
                        date: formatDateMedium(examDate),
                        time: formatTime(examDate),
                        status: currentStatus,
                        references: parsedRefs,
                        passingScore: targetPercentage,
                        highestScore: highestScore,
                        goalMet: goalMet
                    ))
                }
            }

            return LearnerScheduleData(
                schedule: schedule,
                standing: standing,
                cohortName: cohortName,
                cohortStatus: cohortStatus
            )

        } catch {
            errorMessage = error.localizedDescription
            return LearnerScheduleData()
        }
    }

    // MARK: - Admin Telemetry

    func fetchAdminTelemetry() async -> AdminTelemetryData {
        isLoading = true
        defer { isLoading = false }

        do {
            // Call the telemetry API endpoint
            let url = URL(string: "https://your-project.supabase.co/functions/v1/telemetry")!
            var request = URLRequest(url: url)
            request.setValue("Bearer \(authService.currentSession?.accessToken ?? "")", forHTTPHeaderField: "Authorization")
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")

            let (data, _) = try await URLSession.shared.data(for: request)
            let telemetry = try JSONDecoder().decode(TelemetryResponse.self, from: data)

            return AdminTelemetryData(
                studentCount: telemetry.studentCount,
                facultyCount: telemetry.facultyCount,
                storageUsedGb: telemetry.storageUsedGb,
                storageTotalGb: telemetry.storageTotalGb,
                genRequestsK: telemetry.genRequestsK,
                evalRequestsK: telemetry.evalRequestsK,
                weeklyChart: telemetry.weeklyChart,
                backendHealth: telemetry.backendHealth,
                diagnosticLogs: [] // Would be populated from diagnostics
            )

        } catch {
            errorMessage = error.localizedDescription
            return AdminTelemetryData()
        }
    }

    private func calculateStanding(userId: String, cohortId: String) async -> StandingMetrics {
        do {
            // Get all users in cohort
            let cohortUsersResponse = try await supabase
                .from("Users")
                .select("user_id")
                .eq("cohort_id", value: cohortId)
                .execute()

            let cohortUserIds = (try? cohortUsersResponse.value as? [[String: Any]])?.compactMap { $0["user_id"] as? String } ?? []

            guard !cohortUserIds.isEmpty else {
                return StandingMetrics(rank: "N/A", average: 0, completedCount: 0, isReady: false)
            }

            // Get completed attempts for all cohort users
            let attemptsResponse = try await supabase
                .from("Student Attempts")
                .select("student_id, final_score")
                .in("student_id", value: cohortUserIds)
                .eq("cohort_id", value: cohortId)
                .eq("exam_status", value: "completed")
                .execute()

            var studentAverages: [String: (total: Int, count: Int)] = [:]
            cohortUserIds.forEach { studentAverages[$0] = (0, 0) }

            if let attempts = try? attemptsResponse.value as? [[String: Any]] {
                for attempt in attempts {
                    if let studentId = attempt["student_id"] as? String,
                       let score = attempt["final_score"] as? Int,
                       var avg = studentAverages[studentId] {
                        avg.total += score
                        avg.count += 1
                        studentAverages[studentId] = avg
                    }
                }
            }

            let myData = studentAverages[userId] ?? (0, 0)
            let myAvg = myData.count > 0 ? myData.total / myData.count : 0

            let rankList = studentAverages
                .filter { $0.value.count > 0 }
                .map { (id: $0.key, avg: Double($0.value.total) / Double($0.value.count)) }
                .sorted { $0.avg > $1.avg }

            var calculatedRank = "N/A"
            if let myRankIndex = rankList.firstIndex(where: { $0.id == userId }) {
                let myRank = myRankIndex + 1
                let totalActive = rankList.count
                if totalActive > 1 {
                    let percentile = Int(ceil(Double(myRank) / Double(totalActive) * 100))
                    if percentile <= 10 { calculatedRank = "Top 10%" }
                    else if percentile <= 25 { calculatedRank = "Top 25%" }
                    else if percentile <= 50 { calculatedRank = "Top 50%" }
                    else { calculatedRank = "Rank \(myRank) of \(totalActive)" }
                } else {
                    calculatedRank = "Top 1%"
                }
            }

            return StandingMetrics(
                rank: calculatedRank,
                average: myAvg,
                completedCount: myData.count,
                isReady: myAvg >= 75 && myData.count > 0
            )

        } catch {
            return StandingMetrics(rank: "N/A", average: 0, completedCount: 0, isReady: false)
        }
    }

    // MARK: - Helpers

    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }

    private func formatDateMedium(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM d"
        return formatter.string(from: date)
    }

    private func formatDayOfWeek(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE"
        return formatter.string(from: date)
    }

    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

// MARK: - Data Models

struct FacultyDashboardData {
    var facultyName: String = "Instructor"
    var exams: [DashboardExam] = []
    var totalExams: Int = 0
    var activeExams: Int = 0
    var pendingReviews: Int = 0
    var overallCompletion: String = "N/A"
}

struct DashboardExam: Identifiable {
    let id: String
    let title: String
    let target: String
    let items: Int
    let status: String
    let dueDate: String
}

struct LearnerScheduleData {
    var schedule: [ScheduleItem] = []
    var standing: StandingMetrics = StandingMetrics(rank: "Calculating...", average: 0, completedCount: 0, isReady: false)
    var cohortName: String = "Assigned Review Batch"
    var cohortStatus: String = "Active"
}

struct ScheduleItem: Identifiable {
    let id: String
    let task: String
    let day: String
    let date: String
    let time: String
    let status: String
    let references: [String]
    let passingScore: Int
    let highestScore: Int?
    let goalMet: Bool?
}

struct StandingMetrics {
    let rank: String
    let average: Int
    let completedCount: Int
    let isReady: Bool
}

struct AdminTelemetryData {
    var studentCount: Int = 0
    var facultyCount: Int = 0
    var systemHealth: String = "All Systems Operational"
    var storageUsedGb: Double = 0
    var storageTotalGb: Double = 1.0
    var genRequestsK: Double = 0
    var evalRequestsK: Double = 0
    var weeklyChart: [WeeklyChartPoint] = []
    var backendHealth: BackendHealth = BackendHealth(aiWorker: "Unknown", stalledIngestionJobs: 0)
    var diagnosticLogs: [String] = []
}

struct WeeklyChartPoint: Codable {
    let day: String
    let tokens: Int
}

struct BackendHealth: Codable {
    let aiWorker: String
    let stalledIngestionJobs: Int
}

struct TelemetryResponse: Codable {
    let studentCount: Int
    let facultyCount: Int
    let storageUsedGb: Double
    let storageTotalGb: Double
    let genRequestsK: Double
    let evalRequestsK: Double
    let weeklyChart: [WeeklyChartPoint]
    let backendHealth: BackendHealth
}

struct StudentWithAttempts {
    let id: String
    let examIds: [String]
}
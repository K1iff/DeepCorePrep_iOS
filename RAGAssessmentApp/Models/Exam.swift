import Foundation

struct Exam: Codable, Identifiable {
    let id: String
    let title: String
    let subject: String
    let scheduleStart: Date
    let scheduleEnd: Date?
    let timeLimitMinutes: Int
    let maxAttempts: Int
    let gradingLogic: String
    let globalStatus: String
    let closeAfterDeadline: Bool
    let isVisible: Bool
    let passingScore: Int?
    let passingPercentage: Int?
    let references: [String]?
    let cohortId: String?
    let cohortName: String?
    let cohortStatus: String?
    let createdBy: String?

    enum CodingKeys: String, CodingKey {
        case id = "exam_id"
        case title = "exam_title"
        case subject = "exam_subject"
        case scheduleStart = "schedule_start"
        case scheduleEnd = "schedule_end"
        case timeLimitMinutes = "time_limit_mins"
        case maxAttempts = "max_attempts"
        case gradingLogic = "grading_logic"
        case globalStatus = "global_status"
        case closeAfterDeadline = "close_after_deadline"
        case isVisible = "is_visible"
        case passingScore = "passing_score"
        case passingPercentage = "passing_percentage"
        case references
        case cohortId = "cohort_id"
        case cohortName = "cohort_name"
        case cohortStatus = "cohort_status"
        case createdBy = "created_by"
    }

    var status: ExamStatus {
        ExamStatus.from(raw: globalStatus)
    }

    var targetPercentage: Int {
        passingPercentage ?? passingScore ?? 75
    }

    var formattedStartDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: scheduleStart)
    }

    var formattedEndDate: String? {
        guard let end = scheduleEnd else { return nil }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: end)
    }

    var dayOfWeek: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE"
        return formatter.string(from: scheduleStart)
    }
}

enum ExamStatus: String, CaseIterable {
    case active = "Active"
    case pending = "Pending"
    case inactive = "Inactive"
    case draft = "Draft"
    case failed = "Failed"

    static func from(raw: String) -> ExamStatus {
        let lower = raw.lowercased()
        switch lower {
        case "active": return .active
        case "pending": return .pending
        case "inactive": return .inactive
        case "draft": return .draft
        case "failed": return .failed
        default: return .inactive
        }
    }

    var displayName: String {
        rawValue
    }

    var color: String {
        switch self {
        case .active: return "emerald"
        case .pending: return "amber"
        case .inactive: return "slate"
        case .draft: return "slate"
        case .failed: return "rose"
        }
    }
}

struct StudentAttempt: Codable, Identifiable {
    let id: String
    let examId: String
    let studentId: String
    let cohortId: String?
    let finalScore: Int?
    let examStatus: String
    let completedAt: Date?

    enum CodingKeys: String, CodingKey {
        case id = "attempt_id"
        case examId = "exam_id"
        case studentId = "student_id"
        case cohortId = "cohort_id"
        case finalScore = "final_score"
        case examStatus = "exam_status"
        case completedAt = "completed_at"
    }
}

struct Cohort: Codable, Identifiable {
    let id: String
    let name: String
    let status: String

    enum CodingKeys: String, CodingKey {
        case id = "cohort_id"
        case name = "cohort_name"
        case status
    }

    var isActive: Bool {
        status.lowercased() == "active"
    }
}
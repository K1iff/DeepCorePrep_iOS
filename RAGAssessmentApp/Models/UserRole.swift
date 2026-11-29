import Foundation

enum UserRole: String, Codable, CaseIterable {
    case learner = "learner"
    case faculty = "faculty"
    case admin = "admin"

    var displayName: String {
        switch self {
        case .learner: return "Learner"
        case .faculty: return "Faculty"
        case .admin: return "Admin"
        }
    }

    var homeRoute: String {
        switch self {
        case .learner: return "/learner"
        case .faculty: return "/faculty"
        case .admin: return "/admin"
        }
    }

    static func from(raw: Any?) -> UserRole? {
        guard let raw = raw else { return nil }

        if let number = raw as? Int {
            switch number {
            case 1: return .learner
            case 2: return .faculty
            case 3: return .admin
            default: return nil
            }
        }

        if let string = raw as? String {
            let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
            if let intValue = Int(trimmed) {
                switch intValue {
                case 1: return .learner
                case 2: return .faculty
                case 3: return .admin
                default: break
                }
            }

            let lower = trimmed.lowercased()
            if lower == "learner" || lower == "student" || lower.contains("learner") || lower.contains("student") || lower.contains("reviewer") {
                return .learner
            }
            if lower == "faculty" || lower == "teacher" || lower.contains("faculty") || lower.contains("teacher") || lower.contains("instructor") {
                return .faculty
            }
            if lower == "admin" || lower.contains("admin") || lower.contains("administrator") {
                return .admin
            }
        }

        return nil
    }
}
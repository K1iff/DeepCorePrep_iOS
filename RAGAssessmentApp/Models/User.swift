import Foundation

struct User: Codable, Identifiable {
    let id: String
    let email: String?
    let name: String?
    let roleId: Int?
    let cohortId: String?
    let accountStatus: String?
    let lastLogin: Date?
    let userMetadata: [String: AnyCodable]?
    let appMetadata: [String: AnyCodable]?

    enum CodingKeys: String, CodingKey {
        case id = "user_id"
        case email
        case name
        case roleId = "role_id"
        case cohortId = "cohort_id"
        case accountStatus = "account_status"
        case lastLogin = "last_login"
        case userMetadata = "user_metadata"
        case appMetadata = "app_metadata"
    }

    var role: UserRole? {
        // Check metadata first
        if let role = userMetadata?["role"]?.value as? String,
           let userRole = UserRole.from(raw: role) {
            return userRole
        }
        if let role = appMetadata?["role"]?.value as? String,
           let userRole = UserRole.from(raw: role) {
            return userRole
        }
        if let roleId = userMetadata?["role_id"]?.value as? Int,
           let userRole = UserRole.from(raw: roleId) {
            return userRole
        }
        if let roleId = appMetadata?["role_id"]?.value as? Int,
           let userRole = UserRole.from(raw: roleId) {
            return userRole
        }
        // Fall back to database role_id
        if let roleId = roleId {
            return UserRole.from(raw: roleId)
        }
        return nil
    }

    var isActive: Bool {
        accountStatus?.lowercased() == "active"
    }
}

struct AnyCodable: Codable {
    let value: Any

    init(_ value: Any) {
        self.value = value
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            value = NSNull()
        } else if let bool = try? container.decode(Bool.self) {
            value = bool
        } else if let int = try? container.decode(Int.self) {
            value = int
        } else if let double = try? container.decode(Double.self) {
            value = double
        } else if let string = try? container.decode(String.self) {
            value = string
        } else if let array = try? container.decode([AnyCodable].self) {
            value = array.map { $0.value }
        } else if let dict = try? container.decode([String: AnyCodable].self) {
            value = dict.mapValues { $0.value }
        } else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Cannot decode AnyCodable")
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch value {
        case is NSNull:
            try container.encodeNil()
        case let bool as Bool:
            try container.encode(bool)
        case let int as Int:
            try container.encode(int)
        case let double as Double:
            try container.encode(double)
        case let string as String:
            try container.encode(string)
        case let array as [Any]:
            try container.encode(array.map { AnyCodable($0) })
        case let dict as [String: Any]:
            try container.encode(dict.mapValues { AnyCodable($0) })
        default:
            throw EncodingError.invalidValue(value, EncodingError.Context(codingPath: encoder.codingPath, debugDescription: "Cannot encode AnyCodable"))
        }
    }
}
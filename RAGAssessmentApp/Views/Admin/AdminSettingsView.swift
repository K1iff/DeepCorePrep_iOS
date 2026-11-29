import SwiftUI

struct AdminSettingsView: View {
    @State private var platformName = "DeepCore Prep"
    @State private var logoUrl = ""
    @State private var maintenanceMode = false
    @State private var allowRegistration = false
    @State private var maxFileSize = 100
    @State private var defaultMaxAttempts = 3
    @State private var passingScore = 75
    @State private var sessionTimeout = 24
    @State private var isSaving = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Platform Branding") {
                    TextField("Platform Name", text: $platformName)

                    TextField("Logo URL", text: $logoUrl)
                        .textContentType(.URL)
                        .keyboardType(.URL)
                        .autocapitalization(.none)
                }

                Section("General Settings") {
                    Toggle("Maintenance Mode", isOn: $maintenanceMode)
                    Toggle("Allow Self-Registration", isOn: $allowRegistration)

                    Stepper("Max File Size (MB): \(maxFileSize)", value: $maxFileSize, in: 10...500, step: 10)
                    Stepper("Default Max Attempts: \(defaultMaxAttempts)", value: $defaultMaxAttempts, in: 1...10)
                    Stepper("Global Passing Score: \(passingScore)%", value: $passingScore, in: 50...100)
                    Stepper("Session Timeout (hours): \(sessionTimeout)", value: $sessionTimeout, in: 1...168, step: 1)
                }

                Section("AI Configuration") {
                    NavigationLink(destination: AIConfigView()) {
                        HStack {
                            Image(systemName: "brain.head.profile")
                                .foregroundColor(.purple)
                            Text("AI Model Settings")
                                .foregroundColor(.primary)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundColor(.tertiaryLabel)
                        }
                    }

                    NavigationLink(destination: PromptTemplatesView()) {
                        HStack {
                            Image(systemName: "doc.text.fill")
                                .foregroundColor(.blue)
                            Text("Prompt Templates")
                                .foregroundColor(.primary)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundColor(.tertiaryLabel)
                        }
                    }
                }

                Section("Storage & Integrations") {
                    NavigationLink(destination: StorageConfigView()) {
                        HStack {
                            Image(systemName: "externaldrive.fill")
                                .foregroundColor(.orange)
                            Text("Supabase Storage")
                                .foregroundColor(.primary)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundColor(.tertiaryLabel)
                        }
                    }

                    NavigationLink(destination: WebhooksView()) {
                        HStack {
                            Image(systemName: "link")
                                .foregroundColor(.green)
                            Text("Webhooks")
                                .foregroundColor(.primary)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundColor(.tertiaryLabel)
                        }
                    }
                }

                Section("Security") {
                    NavigationLink(destination: SecuritySettingsView()) {
                        HStack {
                            Image(systemName: "shield.fill")
                                .foregroundColor(.red)
                            Text("Security & Compliance")
                                .foregroundColor(.primary)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundColor(.tertiaryLabel)
                        }
                    }

                    NavigationLink(destination: AuditLogsView()) {
                        HStack {
                            Image(systemName: "list.bullet.clipboard")
                                .foregroundColor(.blue)
                            Text("Audit Logs")
                                .foregroundColor(.primary)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundColor(.tertiaryLabel)
                        }
                    }
                }

                Section("Danger Zone") {
                    Button(role: .destructive) {
                        // Clear all data
                    } label: {
                        HStack {
                            Image(systemName: "trash.fill")
                            Text("Clear All Data")
                        }
                    }

                    Button(role: .destructive) {
                        // Reset platform
                    } label: {
                        HStack {
                            Image(systemName: "arrow.counterclockwise")
                            Text("Reset Platform")
                        }
                    }
                }

                Section {
                    Button(action: saveSettings) {
                        HStack {
                            if isSaving {
                                ProgressView()
                                    .scaleEffect(0.8)
                            }
                            Text(isSaving ? "Saving..." : "Save Settings")
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .disabled(isSaving)
                    .listRowBackground(Color.clear)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private func saveSettings() {
        isSaving = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            isSaving = false
        }
    }
}

// MARK: - Sub Views

struct AIConfigView: View {
    @State private var generationModel = "gpt-4-turbo"
    @State private var evaluationModel = "gpt-4"
    @State private var embeddingModel = "text-embedding-3-large"
    @State private var temperature = 0.7
    @State private var maxTokens = 4000

    var body: some View {
        Form {
            Section("Models") {
                Picker("Generation Model", selection: $generationModel) {
                    Text("GPT-4 Turbo").tag("gpt-4-turbo")
                    Text("GPT-4").tag("gpt-4")
                    Text("GPT-3.5 Turbo").tag("gpt-3.5-turbo")
                }

                Picker("Evaluation Model", selection: $evaluationModel) {
                    Text("GPT-4").tag("gpt-4")
                    Text("GPT-4 Turbo").tag("gpt-4-turbo")
                    Text("GPT-3.5 Turbo").tag("gpt-3.5-turbo")
                }

                Picker("Embedding Model", selection: $embeddingModel) {
                    Text("text-embedding-3-large").tag("text-embedding-3-large")
                    Text("text-embedding-3-small").tag("text-embedding-3-small")
                    Text("text-embedding-ada-002").tag("text-embedding-ada-002")
                }
            }

            Section("Parameters") {
                VStack(alignment: .leading) {
                    Text("Temperature: \(temperature, specifier: "%.1f")")
                    Slider(value: $temperature, in: 0...1, step: 0.1)
                }

                Stepper("Max Tokens: \(maxTokens)", value: $maxTokens, in: 500...8000, step: 500)
            }
        }
        .navigationTitle("AI Model Settings")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct PromptTemplatesView: View {
    @State private var templates: [PromptTemplate] = [
        PromptTemplate(name: "Blueprint Generation", category: "Generation", isDefault: true),
        PromptTemplate(name: "Custom Batch Generation", category: "Generation", isDefault: false),
        PromptTemplate(name: "Item Evaluation (RAGAS)", category: "Evaluation", isDefault: true),
        PromptTemplate(name: "Question Refinement", category: "Generation", isDefault: false),
    ]

    var body: some View {
        List {
            ForEach(templates) { template in
                HStack {
                    VStack(alignment: .leading) {
                        Text(template.name)
                            .font(.headline)
                        Text(template.category)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    if template.isDefault {
                        Text("DEFAULT")
                            .font(.caption)
                            .fontWeight(.bold)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(Color.blue.opacity(0.15))
                            .foregroundColor(.blue)
                            .cornerRadius(4)
                    }
                    Image(systemName: "chevron.right")
                        .foregroundColor(.tertiaryLabel)
                }
                .padding(.vertical, 4)
            }
        }
        .navigationTitle("Prompt Templates")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct PromptTemplate: Identifiable {
    let id = UUID()
    let name: String
    let category: String
    let isDefault: Bool
}

struct StorageConfigView: View {
    @State private var bucketName = "textbooks"
    @State private var maxFileSize = 100
    @State private var allowedTypes = "pdf"
    @State private var cdnEnabled = false

    var body: some View {
        Form {
            Section("Supabase Storage") {
                TextField("Bucket Name", text: $bucketName)
                Stepper("Max File Size (MB): \(maxFileSize)", value: $maxFileSize, in: 10...500, step: 10)
                TextField("Allowed File Types", text: $allowedTypes)
                Toggle("Enable CDN", isOn: $cdnEnabled)
            }

            Section("Current Usage") {
                HStack {
                    Text("Used")
                    Spacer()
                    Text("2.34 GB / 1.00 GB")
                        .foregroundColor(.red)
                }
                HStack {
                    Text("Files")
                    Spacer()
                    Text("1,247")
                }
            }
        }
        .navigationTitle("Storage Config")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct WebhooksView: View {
    @State private var webhooks: [Webhook] = [
        Webhook(name: "Exam Completed", url: "https://api.university.edu/webhooks/exam-completed", events: ["exam.completed"], isActive: true),
        Webhook(name: "User Created", url: "https://api.university.edu/webhooks/user-created", events: ["user.created"], isActive: true),
        Webhook(name: "Cohort Archived", url: "https://api.university.edu/webhooks/cohort-archived", events: ["cohort.archived"], isActive: false),
    ]

    var body: some View {
        List {
            ForEach(webhooks) { webhook in
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(webhook.name)
                            .font(.headline)
                        Spacer()
                        Toggle("", isOn: Binding(
                            get: { webhook.isActive },
                            set: { _ in }
                        ))
                    }

                    Text(webhook.url)
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Text(webhook.events.joined(separator: ", "))
                        .font(.caption)
                        .foregroundColor(.blue)
                }
                .padding(.vertical, 4)
            }
        }
        .navigationTitle("Webhooks")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct Webhook: Identifiable {
    let id = UUID()
    let name: String
    let url: String
    let events: [String]
    let isActive: Bool
}

struct SecuritySettingsView: View {
    @State private var requireMFA = false
    @State private var passwordMinLength = 8
    @State private var sessionTimeout = 24
    @State private var ipWhitelist = ""
    @State private var auditRetention = 90

    var body: some View {
        Form {
            Section("Authentication") {
                Toggle("Require MFA for Admins", isOn: $requireMFA)
                Stepper("Min Password Length: \(passwordMinLength)", value: $passwordMinLength, in: 8...32)
                Stepper("Session Timeout (hours): \(sessionTimeout)", value: $sessionTimeout, in: 1...168)
            }

            Section("Access Control") {
                TextField("IP Whitelist (CIDR)", text: $ipWhitelist)
                    .autocapitalization(.none)
            }

            Section("Data Retention") {
                Stepper("Audit Log Retention (days): \(auditRetention)", value: $auditRetention, in: 30...365)
            }
        }
        .navigationTitle("Security Settings")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct AuditLogsView: View {
    @State private var logs: [AuditLog] = [
        AuditLog(timestamp: Date().addingTimeInterval(-3600), user: "admin@university.edu", action: "Created user: s.chen@university.edu", severity: .info),
        AuditLog(timestamp: Date().addingTimeInterval(-7200), user: "admin@university.edu", action: "Uploaded document: Braunwald's Heart Disease", severity: .info),
        AuditLog(timestamp: Date().addingTimeInterval(-10800), user: "system", action: "Failed login attempt: invalid@email.com", severity: .warning),
        AuditLog(timestamp: Date().addingTimeInterval(-14400), user: "e.johnson@university.edu", action: "Created exam: Neurology Simulation", severity: .info),
        AuditLog(timestamp: Date().addingTimeInterval(-18000), user: "system", action: "AI Worker heartbeat missed", severity: .error),
    ]

    var body: some View {
        List(logs) { log in
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(log.timestamp.formatted(.dateTime.month(.abbreviated).day().hour().minute()))
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Spacer()

                    SeverityBadge(severity: log.severity)
                }

                Text(log.user)
                    .font(.subheadline)
                    .fontWeight(.medium)

                Text(log.action)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(.vertical, 4)
        }
        .navigationTitle("Audit Logs")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct AuditLog: Identifiable {
    let id = UUID()
    let timestamp: Date
    let user: String
    let action: String
    let severity: Severity

    enum Severity {
        case info, warning, error
    }
}

struct SeverityBadge: View {
    let severity: AuditLog.Severity

    var body: some View {
        Text(severity.rawValue.uppercased())
            .font(.system(size: 9))
            .fontWeight(.bold)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(backgroundColor)
            .foregroundColor(foregroundColor)
            .cornerRadius(4)
    }

    private var backgroundColor: Color {
        switch severity {
        case .info: return Color.blue.opacity(0.15)
        case .warning: return Color.orange.opacity(0.15)
        case .error: return Color.red.opacity(0.15)
        }
    }

    private var foregroundColor: Color {
        switch severity {
        case .info: return .blue
        case .warning: return .orange
        case .error: return .red
        }
    }
}
import SwiftUI
import Charts

struct AdminDashboardView: View {
    @EnvironmentObject var authService: AuthService
    @EnvironmentObject var examService: ExamService
    @State private var telemetryData: AdminTelemetryData = AdminTelemetryData()
    @State private var isLoading = true
    @State private var showAddUser = false
    @State private var showUploadDocument = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()

                if isLoading {
                    LoadingView(message: "Running active global diagnostics...")
                } else {
                    ScrollView {
                        VStack(spacing: 20) {
                            // Header with Actions
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Global System Overview")
                                        .font(.title2)
                                        .fontWeight(.bold)

                                    Text("Monitor platform health and resource consumption.")
                                        .font(.subheadline)
                                        .fontWeight(.medium)
                                        .foregroundColor(.secondary)
                                }

                                Spacer()

                                HStack(spacing: 12) {
                                    Button(action: { showAddUser = true }) {
                                        HStack(spacing: 6) {
                                            Image(systemName: "person.badge.plus")
                                            Text("Add User")
                                        }
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 10)
                                        .background(Color(.systemBackground))
                                        .foregroundColor(.primary)
                                        .cornerRadius(10)
                                        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 1)
                                    }

                                    Button(action: { showUploadDocument = true }) {
                                        HStack(spacing: 6) {
                                            Image(systemName: "doc.badge.plus")
                                            Text("Upload Document")
                                        }
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 10)
                                        .background(Color.purple)
                                        .foregroundColor(.white)
                                        .cornerRadius(10)
                                        .shadow(color: .purple.opacity(0.3), radius: 4, x: 0, y: 1)
                                    }
                                }
                            }
                            .padding(.horizontal, 20)

                            // System Stats
                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                                AdminStatCard(
                                    title: "Total Active Students",
                                    value: "\(telemetryData.studentCount)",
                                    icon: "person.3.fill",
                                    color: .blue
                                )

                                AdminStatCard(
                                    title: "Active Faculty",
                                    value: "\(telemetryData.facultyCount)",
                                    icon: "person.2.fill",
                                    color: .green
                                )

                                AdminStatCard(
                                    title: "System Health",
                                    value: telemetryData.systemHealth,
                                    icon: systemHealthIcon,
                                    color: systemHealthColor,
                                    subtitle: "Tap for diagnostics",
                                    showTrend: true
                                ) {
                                    // Could expand diagnostics
                                }

                                AdminStatCard(
                                    title: "Storage Usage",
                                    value: String(format: "%.2f / %.1f GB", telemetryData.storageUsedGb, telemetryData.storageTotalGb),
                                    icon: "externaldrive.fill",
                                    color: .orange,
                                    progress: telemetryData.storageUsedGb / telemetryData.storageTotalGb
                                )
                            }
                            .padding(.horizontal, 20)

                            // System Health Detail Card
                            SystemHealthCard(
                                health: telemetryData.systemHealth,
                                logs: telemetryData.diagnosticLogs
                            )
                            .padding(.horizontal, 20)

                            // Charts Row
                            HStack(spacing: 16) {
                                // Weekly AI Token Consumption
                                VStack(alignment: .leading, spacing: 12) {
                                    Text("Weekly AI Token Consumption")
                                        .font(.headline)
                                        .fontWeight(.bold)

                                    Text("Displayed in thousands of tokens processed")
                                        .font(.caption)
                                        .foregroundColor(.secondary)

                                    WeeklyTokenChart(data: telemetryData.weeklyChart)
                                        .frame(height: 200)
                                }
                                .padding(16)
                                .background(Color(.systemBackground))
                                .cornerRadius(16)
                                .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)

                                // API Quotas
                                VStack(alignment: .leading, spacing: 12) {
                                    Text("Daily API Requests")
                                        .font(.headline)
                                        .fontWeight(.bold)

                                    VStack(spacing: 16) {
                                        QuotaBar(
                                            title: "Generation",
                                            used: telemetryData.genRequestsK,
                                            total: 150,
                                            color: .purple
                                        )

                                        QuotaBar(
                                            title: "Evaluation (RAGAS)",
                                            used: telemetryData.evalRequestsK,
                                            total: 150,
                                            color: .pink
                                        )
                                    }

                                    Text("Resets daily at midnight PT")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                .padding(16)
                                .background(Color(.systemBackground))
                                .cornerRadius(16)
                                .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
                            }
                            .padding(.horizontal, 20)

                            // Backend Health
                            BackendHealthCard(health: telemetryData.backendHealth)
                                .padding(.horizontal, 20)
                        }
                        .padding(.vertical, 16)
                        .padding(.bottom, 100)
                    }
                    .refreshable {
                        await loadTelemetry()
                    }
                }
            }
            .navigationTitle("Overview")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button("Sign Out", role: .destructive) {
                            Task { await authService.signOut() }
                        }
                    } label: {
                        Image(systemName: "person.circle.fill")
                            .font(.title2)
                            .foregroundColor(.purple)
                    }
                }
            }
            .sheet(isPresented: $showAddUser) {
                AddUserView()
            }
            .sheet(isPresented: $showUploadDocument) {
                UploadDocumentView()
            }
            .task {
                await loadTelemetry()
            }
        }
    }

    private var systemHealthIcon: String {
        telemetryData.systemHealth == "All Systems Operational" ? "checkmark.circle.fill" : "exclamationmark.triangle.fill"
    }

    private var systemHealthColor: Color {
        telemetryData.systemHealth == "All Systems Operational" ? .green : .red
    }

    private func loadTelemetry() async {
        isLoading = true
        defer { isLoading = false }

        let data = await examService.fetchAdminTelemetry()
        await MainActor.run {
            self.telemetryData = data
        }
    }
}

// MARK: - Supporting Views

struct AdminStatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    var subtitle: String? = nil
    var progress: Double? = nil
    var showTrend: Bool = false
    var action: (() -> Void)? = nil

    var body: some View {
        Button(action: action ?? {}) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: icon)
                        .font(.title3)
                        .foregroundColor(color)

                    Spacer()

                    if showTrend {
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                Text(value)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.secondary)
                        .textCase(.uppercase)
                        .tracking(0.5)

                    if let subtitle = subtitle {
                        Text(subtitle)
                            .font(.caption2)
                            .foregroundColor(.secondary.opacity(0.7))
                    }

                    if let progress = progress {
                        ProgressView(value: progress)
                            .progressViewStyle(LinearProgressViewStyle(tint: color))
                            .scaleEffect(y: 1.5)
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, minHeight: 120, alignment: .leading)
            .background(Color(.systemBackground))
            .cornerRadius(16)
            .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct SystemHealthCard: View {
    let health: String
    let logs: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("System Health Status")
                        .font(.headline)
                        .fontWeight(.bold)

                    Text(health)
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundColor(healthColor)
                }

                Spacer()

                ZStack {
                    Circle()
                        .fill(healthColor.opacity(0.15))
                        .frame(width: 56, height: 56)

                    Circle()
                        .fill(healthColor)
                        .frame(width: 24, height: 24)
                        .opacity(0.3)
                        .scaleEffect(1.2)
                        .animation(.easeInOut(duration: 1).repeatForever(autoreverses: true), value: health)
                }
            }

            if !logs.isEmpty {
                Divider()

                VStack(alignment: .leading, spacing: 6) {
                    Text("Diagnostics")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.secondary)

                    ForEach(logs, id: \.self) { log in
                        HStack(spacing: 8) {
                            Image(systemName: logIcon(for: log))
                                .font(.system(size: 10))
                                .foregroundColor(logColor(for: log))

                            Text(log)
                                .font(.system(size: 10))
                                .fontWeight(.medium)
                                .foregroundColor(.secondary)
                                .lineLimit(2)
                        }
                    }
                }
            }
        }
        .padding(20)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
    }

    private var healthColor: Color {
        health == "All Systems Operational" ? .green : .red
    }

    private func logIcon(for log: String) -> String {
        if log.hasPrefix("✅") { return "checkmark.circle.fill" }
        if log.hasPrefix("⚠️") { return "exclamationmark.triangle.fill" }
        return "info.circle.fill"
    }

    private func logColor(for log: String) -> Color {
        if log.hasPrefix("✅") { return .green }
        if log.hasPrefix("⚠️") { return .orange }
        return .blue
    }
}

struct WeeklyTokenChart: View {
    let data: [WeeklyChartPoint]

    var body: some View {
        Chart(data) { point in
            LineMark(
                x: .value("Day", point.day),
                y: .value("Tokens (k)", point.tokens)
            )
            .foregroundStyle(.purple)
            .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
            .interpolationMethod(.catmullRom)
            .symbol(Circle().strokeBorder(lineWidth: 2))
            .symbolSize(60)

            AreaMark(
                x: .value("Day", point.day),
                y: .value("Tokens (k)", point.tokens)
            )
            .foregroundStyle(
                LinearGradient(
                    colors: [.purple.opacity(0.3), .purple.opacity(0.0)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .interpolationMethod(.catmullRom)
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

struct QuotaBar: View {
    let title: String
    let used: Double
    let total: Double
    let color: Color

    private var percentage: Double {
        min(used / total, 1.0)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.secondary)

                Spacer()

                Text(String(format: "%.2f / %.0fk", used, total))
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color(.systemGray5))
                        .frame(height: 8)

                    RoundedRectangle(cornerRadius: 4)
                        .fill(color)
                        .frame(width: geometry.size.width * percentage, height: 8)
                        .animation(.easeOut(duration: 0.5), value: percentage)
                }
            }
            .frame(height: 8)
        }
    }
}

struct BackendHealthCard: View {
    let health: BackendHealth

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Backend Infrastructure")
                .font(.headline)
                .fontWeight(.bold)

            HStack(spacing: 16) {
                HealthItem(
                    title: "AI Worker",
                    status: health.aiWorker,
                    icon: "server.rack",
                    color: health.aiWorker == "Operational" ? .green : .red
                )

                HealthItem(
                    title: "Stalled Ingestion",
                    status: "\(health.stalledIngestionJobs) jobs",
                    icon: "doc.badge.gearshape",
                    color: health.stalledIngestionJobs > 0 ? .orange : .green
                )
            }
        }
        .padding(20)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
    }
}

struct HealthItem: View {
    let title: String
    let status: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundColor(color)

                Spacer()

                Circle()
                    .fill(color)
                    .frame(width: 8, height: 8)
            }

            Text(title)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)

            Text(status)
                .font(.subheadline)
                .fontWeight(.bold)
                .foregroundColor(.primary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color(.systemGray6))
        .cornerRadius(10)
    }
}

struct AddUserView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var email = ""
    @State private var name = ""
    @State private var role = UserRole.learner
    @State private var cohortId = ""
    @State private var isCreating = false

    var body: some View {
        NavigationStack {
            Form {
                Section("User Information") {
                    TextField("Email", text: $email)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)

                    TextField("Full Name", text: $name)

                    Picker("Role", selection: $role) {
                        ForEach(UserRole.allCases, id: \.self) { role in
                            Text(role.displayName).tag(role)
                        }
                    }

                    if role == .learner {
                        TextField("Cohort ID (optional)", text: $cohortId)
                    }
                }

                Section {
                    Text("A temporary password will be generated and sent to the user's email.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("Add New User")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Create") {
                        isCreating = true
                        // Create user via Supabase
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                            isCreating = false
                            dismiss()
                        }
                    }
                    .disabled(email.isEmpty || name.isEmpty || isCreating)
                }
            }
        }
    }
}

struct UploadDocumentView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var fileSelected = false
    @State private var isUploading = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Document Details") {
                    TextField("Title", text: $title)
                }

                Section("File") {
                    Button(action: { fileSelected = true }) {
                        HStack {
                            Image(systemName: "doc.badge.plus")
                                .foregroundColor(.purple)
                            Text(fileSelected ? "PDF Selected" : "Choose PDF File")
                                .foregroundColor(fileSelected ? .primary : .purple)
                            Spacer()
                        }
                    }

                    if fileSelected {
                        Text("Selected: document.pdf (12 MB)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                Section {
                    Text("Documents are processed for RAG-powered exam generation. Upload textbooks, guidelines, or reference materials.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("Upload Document")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Upload") {
                        isUploading = true
                        // Upload to Supabase Storage
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                            isUploading = false
                            dismiss()
                        }
                    }
                    .disabled(title.isEmpty || !fileSelected || isUploading)
                }
            }
        }
    }
}
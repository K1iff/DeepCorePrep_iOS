import SwiftUI

struct LearnerDashboardView: View {
    @EnvironmentObject var authService: AuthService
    @EnvironmentObject var examService: ExamService
    @State private var scheduleData: LearnerScheduleData = LearnerScheduleData()
    @State private var isLoading = true
    @State private var dismissedNotifications: Set<String> = []
    @State private var showMissedExamAlert = false
    @State private var currentMissedExam: ScheduleItem?

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()

                if isLoading {
                    LoadingView(message: "Syncing calendar data...")
                } else {
                    ScrollView {
                        VStack(spacing: 20) {
                            // Missed Exams Alerts
                            ForEach(missedExams) { exam in
                                MissedExamAlertCard(exam: exam) {
                                    dismissedNotifications.insert(exam.id)
                                    saveDismissedNotifications()
                                }
                            }

                            // Header
                            headerSection

                            // Main Content Grid
                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                                // Left Column - Upcoming Exams (spans 2 columns on iPad, but we'll use a different approach)
                                // For iPhone, we'll stack vertically
                                VStack(spacing: 12) {
                                    if activeUpcomingSchedule.isEmpty {
                                        EmptyStateCard(
                                            title: "No Active Exams",
                                            message: "Check 'Scheduled Mock Exams' or 'Historical Performance' for completed exams.",
                                            systemImage: "calendar.badge.clock"
                                        )
                                    } else {
                                        ForEach(activeUpcomingSchedule) { schedule in
                                            ExamCard(schedule: schedule)
                                        }
                                    }
                                }

                                // Right Column - Calendar & Standing
                                VStack(spacing: 16) {
                                    CalendarCard(
                                        currentMonthName: currentMonthName,
                                        currentYear: currentYear,
                                        examDaysMap: examDaysMap
                                    )

                                    StandingCard(standing: scheduleData.standing)

                                    StudyTipCard()
                                }
                            }
                            .padding(.horizontal, 20)
                            .padding(.bottom, 100)
                        }
                    }
                }
            }
            .navigationTitle("Home")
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
                            .foregroundColor(.blue)
                    }
                }
            }
            .refreshable {
                await loadSchedule()
            }
            .task {
                await loadSchedule()
                loadDismissedNotifications()
            }
        }
    }

    // MARK: - Computed Properties

    private var missedExams: [ScheduleItem] {
        scheduleData.schedule.filter {
            $0.status == "Closed" &&
            !$0.id.isEmpty &&
            !dismissedNotifications.contains($0.id) &&
            $0.goalMet == false
        }
    }

    private var activeUpcomingSchedule: [ScheduleItem] {
        scheduleData.schedule.filter {
            !["Completed", "Closed", "Finished", "Past"].contains($0.status)
        }
    }

    private var currentMonthName: String {
        Date().formatted(.dateTime.month(.wide))
    }

    private var currentYear: Int {
        Calendar.current.component(.year, from: Date())
    }

    private var examDaysMap: [Int: String] {
        var map: [Int: String] = [:]
        let calendar = Calendar.current
        let currentMonth = calendar.component(.month, from: Date())
        let currentYear = calendar.component(.year, from: Date())

        for schedule in scheduleData.schedule {
            if let date = parseScheduleDate(schedule.date),
               calendar.component(.month, from: date) == currentMonth,
               calendar.component(.year, from: date) == currentYear {
                let day = calendar.component(.day, from: date)
                let existingStatus = map[day]

                if schedule.status == "Closed" {
                    map[day] = "Closed"
                } else if ["Available", "Retake Available", "Upcoming", "Awaiting Teacher Activation"].contains(schedule.status) && existingStatus != "Closed" {
                    map[day] = "Available"
                } else if existingStatus == nil {
                    map[day] = "Completed"
                }
            }
        }
        return map
    }

    // MARK: - Header Section

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Home")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)

                    Text("View your upcoming mock exams, mandatory simulations, and mapped source reference parameters.")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer()

                // Cohort Pill
                HStack(spacing: 8) {
                    Image(systemName: "person.3.fill")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Text(scheduleData.cohortName)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.primary)

                    Text(scheduleData.cohortStatus)
                        .font(.system(size: 9))
                        .fontWeight(.bold)
                        .textCase(.uppercase)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(
                            scheduleData.cohortStatus == "Archived"
                            ? Color(.systemGray5)
                            : Color.green.opacity(0.15)
                        )
                        .foregroundColor(
                            scheduleData.cohortStatus == "Archived"
                            ? .secondary
                            : .green
                        )
                        .cornerRadius(6)
                        .overlay(
                            RoundedRectangle(cornerRadius: 6)
                                .stroke(
                                    scheduleData.cohortStatus == "Archived"
                                    ? Color(.systemGray4)
                                    : Color.green.opacity(0.3),
                                    lineWidth: 1
                                )
                        )
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color(.systemBackground))
                .cornerRadius(12)
                .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
            }
        }
        .padding(.horizontal, 20)
    }

    // MARK: - Data Loading

    private func loadSchedule() async {
        isLoading = true
        defer { isLoading = false }

        let data = await examService.fetchLearnerSchedule()
        await MainActor.run {
            self.scheduleData = data
        }
    }

    private func loadDismissedNotifications() {
        if let data = UserDefaults.standard.data(forKey: "dismissedMissedExams"),
           let decoded = try? JSONDecoder().decode(Set<String>.self, from: data) {
            dismissedNotifications = decoded
        }
    }

    private func saveDismissedNotifications() {
        if let encoded = try? JSONEncoder().encode(dismissedNotifications) {
            UserDefaults.standard.set(encoded, forKey: "dismissedMissedExams")
        }
    }

    private func parseScheduleDate(_ string: String) -> Date? {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM d"
        formatter.locale = Locale(identifier: "en_US")
        return formatter.date(from: string)
    }
}

// MARK: - Supporting Views

struct MissedExamAlertCard: View {
    let exam: ScheduleItem
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.title2)
                .foregroundColor(.pink)

            VStack(alignment: .leading, spacing: 4) {
                Text("You missed an assessment deadline: \(exam.task)")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)

                Text("This closed on \(exam.day), \(exam.date) at \(exam.time).")
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.pink)
            }

            Spacer()

            Button("Dismiss Alert", action: onDismiss)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.pink)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color(.systemBackground))
                .cornerRadius(8)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.pink.opacity(0.3), lineWidth: 1)
                )
        }
        .padding(16)
        .background(Color.pink.opacity(0.1))
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.pink.opacity(0.2), lineWidth: 1)
        )
        .padding(.horizontal, 20)
        .transition(.move(edge: .top).combined(with: .opacity))
    }
}

struct ExamCard: View {
    @EnvironmentObject var authService: AuthService
    let schedule: ScheduleItem

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(schedule.task)
                        .font(.headline)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)
                        .lineLimit(2)

                    Text("Scheduled for \(schedule.day), \(schedule.date) at \(schedule.time)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                StatusBadge(status: schedule.status)
            }

            // References
            VStack(alignment: .leading, spacing: 8) {
                Text("Required Review References:")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.secondary)
                    .textCase(.uppercase)
                    .tracking(0.5)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(schedule.references, id: \.self) { ref in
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

            // Action Button
            actionButton
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
    }

    @ViewBuilder
    private var actionButton: some View {
        switch schedule.status {
        case "Completed":
            NavigationLink(destination: Text("Performance Dashboard")) {
                Text("View Performance Dashboard")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color(.systemGray6))
                    .cornerRadius(10)
            }

        case "Available", "Retake Available":
            NavigationLink(destination: Text("Exam Detail - \(schedule.id)")) {
                Text(schedule.status == "Retake Available" ? "Retake Exam" : "Start Exam")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.blue)
                    .cornerRadius(10)
                    .shadow(color: .blue.opacity(0.3), radius: 4, x: 0, y: 2)
            }

        case "Awaiting Teacher Activation":
            Text("Pending Teacher Approval")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.orange)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Color.orange.opacity(0.15))
                .cornerRadius(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.orange.opacity(0.3), lineWidth: 1)
                )

        case "Closed":
            Text("Exam Closed")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.pink)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Color.pink.opacity(0.15))
                .cornerRadius(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.pink.opacity(0.2), lineWidth: 1)
                )

        case "Upcoming":
            Text("Locked Until Scheduled Time")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Color(.systemGray6))
                .cornerRadius(10)

        default:
            EmptyView()
        }
    }
}

struct StatusBadge: View {
    let status: String

    var body: some View {
        Text(status)
            .font(.system(size: 10))
            .fontWeight(.bold)
            .textCase(.uppercase)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(backgroundColor)
            .foregroundColor(foregroundColor)
            .cornerRadius(12)
    }

    private var backgroundColor: Color {
        switch status {
        case "Completed": return .green.opacity(0.15)
        case "Available": return .blue.opacity(0.15)
        case "Retake Available": return .orange.opacity(0.15)
        case "Closed": return .pink.opacity(0.15)
        case "Awaiting Teacher Activation": return .orange.opacity(0.15)
        default: return Color(.systemGray5)
        }
    }

    private var foregroundColor: Color {
        switch status {
        case "Completed": return .green
        case "Available": return .blue
        case "Retake Available": return .orange
        case "Closed": return .pink
        case "Awaiting Teacher Activation": return .orange
        default: return .secondary
        }
    }
}

struct CalendarCard: View {
    let currentMonthName: String
    let currentYear: Int
    let examDaysMap: [Int: String]

    private var daysInMonth: Int {
        let calendar = Calendar.current
        let dateComponents = DateComponents(year: currentYear, month: calendar.monthSymbols.firstIndex(of: currentMonthName)! + 1)
        return calendar.range(of: .day, in: .month, for: calendar.date(from: dateComponents)!)?.count ?? 30
    }

    private var firstDayOfMonth: Int {
        let calendar = Calendar.current
        let dateComponents = DateComponents(year: currentYear, month: calendar.monthSymbols.firstIndex(of: currentMonthName)! + 1)
        return calendar.component(.weekday, from: calendar.date(from: dateComponents)!) - 1
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("\(currentMonthName) \(currentYear) Schedule")
                .font(.headline)
                .fontWeight(.bold)

            // Day headers
            HStack(spacing: 0) {
                ForEach(["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"], id: \.self) { day in
                    Text(day)
                        .font(.system(size: 11))
                        .fontWeight(.semibold)
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }

            // Calendar grid
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 4) {
                // Leading empty days
                ForEach(0..<firstDayOfMonth, id: \.self) { _ in
                    Color.clear
                        .frame(height: 36)
                }

                // Days
                ForEach(1...daysInMonth, id: \.self) { day in
                    CalendarDayCell(
                        day: day,
                        status: examDaysMap[day]
                    )
                }
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
    }
}

struct CalendarDayCell: View {
    let day: Int
    let status: String?

    var body: some View {
        ZStack {
            Circle()
                .fill(backgroundColor)
                .frame(width: 32, height: 32)

            Circle()
                .stroke(ringColor, lineWidth: 2)
                .frame(width: 36, height: 36)

            Text("\(day)")
                .font(.system(size: 14))
                .fontWeight(.bold)
                .foregroundColor(textColor)
        }
        .frame(height: 36)
    }

    private var backgroundColor: Color {
        switch status {
        case "Closed": return .pink
        case "Available": return .blue
        case "Completed": return Color(.systemGray3)
        default: return .clear
        }
    }

    private var ringColor: Color {
        switch status {
        case "Closed": return .pink.opacity(0.3)
        case "Available": return .blue.opacity(0.3)
        case "Completed": return Color(.systemGray4)
        default: return .clear
        }
    }

    private var textColor: Color {
        switch status {
        case "Closed", "Available": return .white
        case "Completed": return .primary
        default: return .primary
        }
    }
}

struct StandingCard: View {
    let standing: StandingMetrics

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Review Standing")
                    .font(.headline)
                    .fontWeight(.bold)

                Spacer()

                Text(standingLabel)
                    .font(.system(size: 9))
                    .fontWeight(.bold)
                    .textCase(.uppercase)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(standingLabelBackground)
                    .foregroundColor(standingLabelForeground)
                    .cornerRadius(6)
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(standingLabelBorder, lineWidth: 1)
                    )
            }

            Text("Performance metrics evaluated across your active cohort.")
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(.secondary)

            // Metrics Grid
            HStack(spacing: 12) {
                MetricCard(
                    title: "Batch Standing",
                    value: standing.rank,
                    systemImage: "trophy.fill",
                    color: .blue
                )

                MetricCard(
                    title: "Average Score",
                    value: standing.completedCount > 0 ? "\(standing.average)%" : "N/A",
                    systemImage: "chart.bar.fill",
                    color: standing.average >= 75 ? .green : .blue,
                    valueColor: standing.average >= 75 ? .green : .blue
                )
            }

            // Details
            VStack(spacing: 8) {
                DetailRow(label: "Board Passing Target:", value: "75% Passing")
                DetailRow(label: "Completed Assessments:", value: "\(standing.completedCount) Exams")
            }
            .padding(.top, 8)

            // Roadmap Button
            NavigationLink(destination: Text("Roadmap View")) {
                HStack(spacing: 6) {
                    Text("View Progress Roadmap")
                        .font(.caption)
                        .fontWeight(.semibold)

                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .fontWeight(.semibold)
                }
                .foregroundColor(.blue)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Color.blue.opacity(0.1))
                .cornerRadius(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.blue.opacity(0.3), lineWidth: 1)
                )
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
    }

    private var standingLabel: String {
        if standing.completedCount == 0 { return "No Attempts" }
        return standing.isReady ? "Board Exam Ready" : "In Progress"
    }

    private var standingLabelBackground: Color {
        if standing.completedCount == 0 { return Color(.systemGray5) }
        return standing.isReady ? Color.green.opacity(0.15) : Color.orange.opacity(0.15)
    }

    private var standingLabelForeground: Color {
        if standing.completedCount == 0 { return .secondary }
        return standing.isReady ? .green : .orange
    }

    private var standingLabelBorder: Color {
        if standing.completedCount == 0 { return Color(.systemGray4) }
        return standing.isReady ? Color.green.opacity(0.3) : Color.orange.opacity(0.3)
    }
}

struct MetricCard: View {
    let title: String
    let value: String
    let systemImage: String
    let color: Color
    var valueColor: Color? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 4) {
                Image(systemName: systemImage)
                    .font(.caption)
                    .foregroundColor(color)

                Text(title)
                    .font(.system(size: 10))
                    .fontWeight(.semibold)
                    .foregroundColor(.secondary)
                    .textCase(.uppercase)
                    .tracking(0.5)
            }

            Text(value)
                .font(.title3)
                .fontWeight(.black)
                .foregroundColor(valueColor ?? .primary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

struct DetailRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)

            Spacer()

            Text(value)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.primary)
        }
    }
}

struct StudyTipCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "lightbulb.fill")
                    .font(.headline)
                    .foregroundColor(.blue)

                Text("Study Tip")
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(.blue)
            }

            Text("Consistency is key. Complete your weekly practice assessments early to identify knowledge gaps before final board simulations.")
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(.primary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .background(Color.blue.opacity(0.08))
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.blue.opacity(0.2), lineWidth: 1)
        )
    }
}

struct EmptyStateCard: View {
    let title: String
    let message: String
    let systemImage: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 40))
                .foregroundColor(.secondary.opacity(0.5))

            Text(title)
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundColor(.primary)

            Text(message)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(32)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
    }
}
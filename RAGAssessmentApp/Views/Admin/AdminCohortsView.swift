import SwiftUI

struct AdminCohortsView: View {
    @State private var cohorts: [AdminCohort] = []
    @State private var isLoading = true
    @State private var showCreateCohort = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()

                if isLoading {
                    LoadingView(message: "Loading cohorts...")
                } else {
                    List {
                        ForEach(cohorts) { cohort in
                            NavigationLink(destination: AdminCohortDetailView(cohort: cohort)) {
                                AdminCohortRow(cohort: cohort)
                            }
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 8, leading: 20, bottom: 8, trailing: 20))
                        }
                    }
                    .listStyle(.plain)
                    .refreshable {
                        await loadCohorts()
                    }
                }
            }
            .navigationTitle("Cohorts")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showCreateCohort = true }) {
                        Image(systemName: "plus")
                            .font(.headline)
                    }
                }
            }
            .sheet(isPresented: $showCreateCohort) {
                CreateCohortView()
            }
            .task {
                await loadCohorts()
            }
        }
    }

    private func loadCohorts() async {
        isLoading = true
        defer { isLoading = false }

        try? await Task.sleep(nanoseconds: 500_000_000)

        await MainActor.run {
            self.cohorts = [
                AdminCohort(id: "1", name: "Fall 2024 Cohort", status: .active, studentCount: 45, facultyCount: 3, examCount: 8, createdDate: Date().addingTimeInterval(-86400*60)),
                AdminCohort(id: "2", name: "Spring 2024 Cohort", status: .active, studentCount: 38, facultyCount: 2, examCount: 6, createdDate: Date().addingTimeInterval(-86400*150)),
                AdminCohort(id: "3", name: "Summer 2024 Intensive", status: .archived, studentCount: 22, facultyCount: 2, examCount: 4, createdDate: Date().addingTimeInterval(-86400*240)),
                AdminCohort(id: "4", name: "Fall 2023 Cohort", status: .archived, studentCount: 52, facultyCount: 4, examCount: 10, createdDate: Date().addingTimeInterval(-86400*400)),
            ]
        }
    }
}

struct AdminCohort: Identifiable {
    let id: String
    let name: String
    let status: CohortStatus
    let studentCount: Int
    let facultyCount: Int
    let examCount: Int
    let createdDate: Date

    enum CohortStatus: String {
        case active = "Active"
        case archived = "Archived"
        case draft = "Draft"
    }
}

struct AdminCohortRow: View {
    let cohort: AdminCohort

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(cohort.name)
                        .font(.headline)
                        .fontWeight(.bold)

                    Text("Created \(cohort.createdDate.formatted(.dateTime.month(.abbreviated).day().year()))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                StatusBadge(status: cohort.status)
            }

            HStack(spacing: 20) {
                StatItem(value: "\(cohort.studentCount)", label: "Students", icon: "person.3.fill")
                StatItem(value: "\(cohort.facultyCount)", label: "Faculty", icon: "person.2.fill")
                StatItem(value: "\(cohort.examCount)", label: "Exams", icon: "doc.text.fill")
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.03), radius: 4, x: 0, y: 1)
    }
}

struct StatItem: View {
    let value: String
    let label: String
    let icon: String

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.caption)
                Text(value)
                    .font(.title3)
                    .fontWeight(.bold)
            }
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

struct StatusBadge: View {
    let status: AdminCohort.CohortStatus

    var body: some View {
        Text(status.rawValue)
            .font(.system(size: 10))
            .fontWeight(.bold)
            .textCase(.uppercase)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(backgroundColor)
            .foregroundColor(foregroundColor)
            .cornerRadius(6)
    }

    private var backgroundColor: Color {
        switch status {
        case .active: return .green.opacity(0.15)
        case .archived: return Color(.systemGray5)
        case .draft: return .blue.opacity(0.15)
        }
    }

    private var foregroundColor: Color {
        switch status {
        case .active: return .green
        case .archived: return .secondary
        case .draft: return .blue
        }
    }
}

struct AdminCohortDetailView: View {
    let cohort: AdminCohort
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Header
                    VStack(alignment: .leading, spacing: 8) {
                        Text(cohort.name)
                            .font(.title)
                            .fontWeight(.bold)

                        HStack {
                            StatusBadge(status: cohort.status)
                            Spacer()
                            Text("Created \(cohort.createdDate.formatted(.dateTime.month(.wide).day().year()))")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.horizontal, 20)

                    // Stats
                    HStack(spacing: 0) {
                        StatCard(value: "\(cohort.studentCount)", label: "Students")
                        Divider().frame(height: 60)
                        StatCard(value: "\(cohort.facultyCount)", label: "Faculty")
                        Divider().frame(height: 60)
                        StatCard(value: "\(cohort.examCount)", label: "Exams")
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
                    .background(Color(.systemBackground))
                    .cornerRadius(16)
                    .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
                    .padding(.horizontal, 20)

                    // Students
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Students")
                            .font(.headline)
                            .fontWeight(.bold)
                            .padding(.horizontal, 20)

                        ForEach(mockStudents) { student in
                            HStack {
                                Circle()
                                    .fill(Color.blue.opacity(0.15))
                                    .frame(width: 36, height: 36)
                                    .overlay(
                                        Text(student.initials)
                                            .font(.caption)
                                            .fontWeight(.bold)
                                            .foregroundColor(.blue)
                                    )

                                VStack(alignment: .leading) {
                                    Text(student.name)
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                    Text(student.email)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }

                                Spacer()

                                Text("\(student.avgScore)%")
                                    .font(.subheadline)
                                    .fontWeight(.bold)
                                    .foregroundColor(student.avgScore >= 75 ? .green : .red)
                            }
                            .padding(.horizontal, 20)
                            .padding(.vertical, 8)
                        }
                    }

                    // Faculty
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Faculty")
                            .font(.headline)
                            .fontWeight(.bold)
                            .padding(.horizontal, 20)

                        ForEach(mockFaculty) { faculty in
                            HStack {
                                Circle()
                                    .fill(Color.green.opacity(0.15))
                                    .frame(width: 36, height: 36)
                                    .overlay(
                                        Text(faculty.initials)
                                            .font(.caption)
                                            .fontWeight(.bold)
                                            .foregroundColor(.green)
                                    )

                                VStack(alignment: .leading) {
                                    Text(faculty.name)
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                    Text(faculty.email)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }

                                Spacer()

                                Text("\(faculty.examsCreated) exams")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .padding(.horizontal, 20)
                            .padding(.vertical, 8)
                        }
                    }

                    // Actions
                    VStack(spacing: 12) {
                        NavigationLink(destination: Text("Manage Students")) {
                            Text("Manage Students")
                                .font(.headline)
                                .fontWeight(.semibold)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(Color.blue)
                                .foregroundColor(.white)
                                .cornerRadius(12)
                        }

                        NavigationLink(destination: Text("Manage Faculty")) {
                            Text("Manage Faculty")
                                .font(.headline)
                                .fontWeight(.semibold)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(Color(.systemGray6))
                                .foregroundColor(.primary)
                                .cornerRadius(12)
                        }

                        if cohort.status == .active {
                            Button(action: { /* Archive */ }) {
                                Text("Archive Cohort")
                                    .font(.headline)
                                    .fontWeight(.semibold)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 16)
                                    .background(Color.orange.opacity(0.15))
                                    .foregroundColor(.orange)
                                    .cornerRadius(12)
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                }
                .padding(.vertical, 20)
            }
            .navigationTitle("Cohort Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private var mockStudents: [MockUser] {
        [
            MockUser(name: "Sarah Chen", email: "s.chen@university.edu", avgScore: 82),
            MockUser(name: "Michael Torres", email: "m.torres@university.edu", avgScore: 78),
            MockUser(name: "David Kim", email: "d.kim@university.edu", avgScore: 75),
        ]
    }

    private var mockFaculty: [MockUser] {
        [
            MockUser(name: "Dr. Emily Johnson", email: "e.johnson@university.edu", avgScore: 0),
            MockUser(name: "Prof. Robert Lee", email: "r.lee@university.edu", avgScore: 0),
        ]
    }
}

struct MockUser {
    let name: String
    let email: String
    let avgScore: Int
    let examsCreated: Int = 0

    var initials: String {
        let components = name.split(separator: " ")
        let first = components.first?.first.map(String.init) ?? ""
        let last = components.dropFirst().first?.first.map(String.init) ?? ""
        return first + last
    }
}

struct StatCard: View {
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title)
                .fontWeight(.bold)

            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

struct CreateCohortView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var status = AdminCohort.CohortStatus.draft
    @State private var isCreating = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Cohort Details") {
                    TextField("Cohort Name", text: $name)
                        .placeholder("Fall 2024 Cohort")

                    Picker("Status", selection: $status) {
                        ForEach([AdminCohort.CohortStatus.draft, .active, .archived], id: \.self) { status in
                            Text(status.rawValue).tag(status)
                        }
                    }
                }

                Section {
                    Text("Students and faculty can be added after creation.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("Create Cohort")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Create") {
                        isCreating = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                            isCreating = false
                            dismiss()
                        }
                    }
                    .disabled(name.isEmpty || isCreating)
                }
            }
        }
    }
}

extension View {
    func placeholder<Content: View>(
        when condition: Bool,
        alignment: Alignment = .leading,
        @ViewBuilder placeholder: () -> Content
    ) -> some View {
        ZStack(alignment: alignment) {
            placeholder().opacity(condition ? 1 : 0)
            self
        }
    }
}
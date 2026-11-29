import SwiftUI

struct AdminUsersView: View {
    @State private var users: [AdminUser] = []
    @State private var isLoading = true
    @State private var searchText = ""
    @State private var selectedRole: UserRole? = nil
    @State private var showAddUser = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()

                if isLoading {
                    LoadingView(message: "Loading users...")
                } else {
                    VStack(spacing: 0) {
                        // Search & Filter
                        VStack(spacing: 12) {
                            HStack {
                                Image(systemName: "magnifyingglass")
                                    .foregroundColor(.secondary)
                                TextField("Search users...", text: $searchText)
                                    .textFieldStyle(PlainTextFieldStyle())
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(Color(.systemBackground))
                            .cornerRadius(10)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    FilterChip(title: "All", isSelected: selectedRole == nil) {
                                        selectedRole = nil
                                    }
                                    ForEach(UserRole.allCases, id: \.self) { role in
                                        FilterChip(title: role.displayName, isSelected: selectedRole == role) {
                                            selectedRole = role
                                        }
                                    }
                                }
                                .padding(.horizontal, 20)
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .background(Color(.systemGroupedBackground))

                        // Users List
                        List {
                            ForEach(filteredUsers) { user in
                                NavigationLink(destination: AdminUserDetailView(user: user)) {
                                    AdminUserRow(user: user)
                                }
                                .listRowBackground(Color.clear)
                                .listRowSeparator(.hidden)
                                .listRowInsets(EdgeInsets(top: 6, leading: 20, bottom: 6, trailing: 20))
                            }
                        }
                        .listStyle(.plain)
                        .refreshable {
                            await loadUsers()
                        }
                    }
                }
            }
            .navigationTitle("Users")
            .navigationBarTitleDisplayMode(.large)
            .searchable(text: $searchText, prompt: "Search users...")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showAddUser = true }) {
                        Image(systemName: "plus")
                            .font(.headline)
                    }
                }
            }
            .sheet(isPresented: $showAddUser) {
                AddUserView()
            }
            .task {
                await loadUsers()
            }
        }
    }

    private var filteredUsers: [AdminUser] {
        users.filter { user in
            let matchesSearch = searchText.isEmpty ||
                user.name.localizedCaseInsensitiveContains(searchText) ||
                user.email.localizedCaseInsensitiveContains(searchText)
            let matchesRole = selectedRole == nil || user.role == selectedRole
            return matchesSearch && matchesRole
        }
    }

    private func loadUsers() async {
        isLoading = true
        defer { isLoading = false }

        try? await Task.sleep(nanoseconds: 500_000_000)

        await MainActor.run {
            self.users = [
                AdminUser(id: "1", name: "Sarah Chen", email: "s.chen@university.edu", role: .learner, cohort: "Fall 2024 Cohort", status: .active, lastLogin: Date().addingTimeInterval(-3600), examsCompleted: 12, avgScore: 82),
                AdminUser(id: "2", name: "Michael Torres", email: "m.torres@university.edu", role: .learner, cohort: "Fall 2024 Cohort", status: .active, lastLogin: Date().addingTimeInterval(-7200), examsCompleted: 10, avgScore: 78),
                AdminUser(id: "3", name: "Dr. Emily Johnson", email: "e.johnson@university.edu", role: .faculty, cohort: nil, status: .active, lastLogin: Date().addingTimeInterval(-1800), examsCompleted: 0, avgScore: 0),
                AdminUser(id: "4", name: "David Kim", email: "d.kim@university.edu", role: .learner, cohort: "Spring 2024 Cohort", status: .active, lastLogin: Date().addingTimeInterval(-86400), examsCompleted: 8, avgScore: 75),
                AdminUser(id: "5", name: "Prof. Robert Lee", email: "r.lee@university.edu", role: .faculty, cohort: nil, status: .active, lastLogin: Date().addingTimeInterval(-3600*2), examsCompleted: 0, avgScore: 0),
                AdminUser(id: "6", name: "Admin User", email: "admin@university.edu", role: .admin, cohort: nil, status: .active, lastLogin: Date().addingTimeInterval(-1800*3), examsCompleted: 0, avgScore: 0),
                AdminUser(id: "7", name: "Lisa Wang", email: "l.wang@university.edu", role: .learner, cohort: "Fall 2024 Cohort", status: .inactive, lastLogin: Date().addingTimeInterval(-86400*7), examsCompleted: 5, avgScore: 71),
            ]
        }
    }
}

struct AdminUser: Identifiable {
    let id: String
    let name: String
    let email: String
    let role: UserRole
    let cohort: String?
    let status: UserStatus
    let lastLogin: Date
    let examsCompleted: Int
    let avgScore: Int

    enum UserStatus {
        case active, inactive, suspended
    }
}

struct AdminUserRow: View {
    let user: AdminUser

    var body: some View {
        HStack(spacing: 16) {
            // Avatar
            ZStack {
                Circle()
                    .fill(roleColor.opacity(0.15))
                    .frame(width: 48, height: 48)

                Text(initials)
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(roleColor)
            }

            // Info
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(user.name)
                        .font(.headline)
                        .fontWeight(.semibold)

                    RoleBadge(role: user.role)

                    if user.status != .active {
                        StatusBadge(status: user.status)
                    }
                }

                Text(user.email)
                    .font(.caption)
                    .foregroundColor(.secondary)

                if let cohort = user.cohort {
                    Text(cohort)
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.blue)
                }
            }

            Spacer()

            // Stats
            VStack(alignment: .trailing, spacing: 4) {
                if user.role == .learner {
                    Text("\(user.examsCompleted) exams")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)

                    Text("Avg: \(user.avgScore)%")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(user.avgScore >= 75 ? .green : .red)
                }

                Text(user.lastLogin, style: .relative)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.03), radius: 4, x: 0, y: 1)
    }

    private var initials: String {
        let components = user.name.split(separator: " ")
        let first = components.first?.first.map(String.init) ?? ""
        let last = components.dropFirst().first?.first.map(String.init) ?? ""
        return first + last
    }

    private var roleColor: Color {
        switch user.role {
        case .learner: return .blue
        case .faculty: return .green
        case .admin: return .purple
        }
    }
}

struct RoleBadge: View {
    let role: UserRole

    var body: some View {
        Text(role.displayName)
            .font(.system(size: 9))
            .fontWeight(.bold)
            .textCase(.uppercase)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(roleColor.opacity(0.15))
            .foregroundColor(roleColor)
            .cornerRadius(4)
    }

    private var roleColor: Color {
        switch role {
        case .learner: return .blue
        case .faculty: return .green
        case .admin: return .purple
        }
    }
}

struct StatusBadge: View {
    let status: AdminUser.UserStatus

    var body: some View {
        Text(status.rawValue.capitalized)
            .font(.system(size: 9))
            .fontWeight(.bold)
            .textCase(.uppercase)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(statusColor.opacity(0.15))
            .foregroundColor(statusColor)
            .cornerRadius(4)
    }

    private var statusColor: Color {
        switch status {
        case .active: return .green
        case .inactive: return .orange
        case .suspended: return .red
        }
    }
}

struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline)
                .fontWeight(.semibold)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(isSelected ? Color.blue : Color(.systemBackground))
                .foregroundColor(isSelected ? .white : .primary)
                .cornerRadius(20)
                .shadow(color: isSelected ? .blue.opacity(0.3) : .black.opacity(0.05), radius: 4, x: 0, y: 1)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct AdminUserDetailView: View {
    let user: AdminUser
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Profile Header
                    HStack(spacing: 16) {
                        ZStack {
                            Circle()
                                .fill(roleColor.opacity(0.15))
                                .frame(width: 80, height: 80)

                            Text(initials)
                                .font(.system(size: 32, weight: .bold))
                                .foregroundColor(roleColor)
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text(user.name)
                                .font(.title2)
                                .fontWeight(.bold)

                            HStack(spacing: 8) {
                                RoleBadge(role: user.role)
                                StatusBadge(status: user.status)
                            }

                            Text(user.email)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }

                        Spacer()
                    }
                    .padding(.horizontal, 20)

                    // Details
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Details")
                            .font(.headline)
                            .fontWeight(.bold)
                            .padding(.horizontal, 20)

                        DetailRow(label: "User ID", value: user.id)
                        DetailRow(label: "Role", value: user.role.displayName)
                        if let cohort = user.cohort {
                            DetailRow(label: "Cohort", value: cohort)
                        }
                        DetailRow(label: "Status", value: user.status.rawValue.capitalized)
                        DetailRow(label: "Last Login", value: user.lastLogin.formatted(.dateTime.month(.wide).day().year().hour().minute()))
                        if user.role == .learner {
                            DetailRow(label: "Exams Completed", value: "\(user.examsCompleted)")
                            DetailRow(label: "Average Score", value: "\(user.avgScore)%")
                        }
                    }
                    .padding(.horizontal, 20)

                    // Actions
                    VStack(spacing: 12) {
                        Button(action: { /* Edit user */ }) {
                            Text("Edit User")
                                .font(.headline)
                                .fontWeight(.semibold)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(Color.blue)
                                .foregroundColor(.white)
                                .cornerRadius(12)
                        }

                        Button(action: { /* Reset password */ }) {
                            Text("Reset Password")
                                .font(.headline)
                                .fontWeight(.semibold)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(Color(.systemGray6))
                                .foregroundColor(.primary)
                                .cornerRadius(12)
                        }

                        if user.status == .active {
                            Button(action: { /* Suspend */ }) {
                                Text("Suspend User")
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
            .navigationTitle("User Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private var initials: String {
        let components = user.name.split(separator: " ")
        let first = components.first?.first.map(String.init) ?? ""
        let last = components.dropFirst().first?.first.map(String.init) ?? ""
        return first + last
    }

    private var roleColor: Color {
        switch user.role {
        case .learner: return .blue
        case .faculty: return .green
        case .admin: return .purple
        }
    }
}

struct DetailRow: View {
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)

            Text(value)
                .font(.subheadline)
                .fontWeight(.medium)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 8)
        .padding(.horizontal, 16)
        .background(Color(.systemBackground))
        .cornerRadius(12)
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
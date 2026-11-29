import SwiftUI

struct LearnerMaterialsView: View {
    @EnvironmentObject var authService: AuthService
    @EnvironmentObject var examService: ExamService
    @State private var materials: [StudyMaterial] = []
    @State private var isLoading = true
    @State private var selectedCategory: MaterialCategory = .all

    enum MaterialCategory: String, CaseIterable {
        case all = "All"
        case textbooks = "Textbooks"
        case notes = "Notes"
        case videos = "Videos"
        case practice = "Practice"
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()

                if isLoading {
                    LoadingView(message: "Loading materials...")
                } else {
                    VStack(spacing: 0) {
                        // Category Filter
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(MaterialCategory.allCases, id: \.self) { category in
                                    CategoryChip(
                                        title: category.rawValue,
                                        isSelected: selectedCategory == category
                                    ) {
                                        selectedCategory = category
                                    }
                                }
                            }
                            .padding(.horizontal, 20)
                        }
                        .padding(.vertical, 12)
                        .background(Color(.systemGroupedBackground))

                        // Materials List
                        ScrollView {
                            LazyVStack(spacing: 12) {
                                if filteredMaterials.isEmpty {
                                    EmptyStateCard(
                                        title: "No Materials",
                                        message: "No study materials found for this category.",
                                        systemImage: "book.closed"
                                    )
                                    .padding(.horizontal, 20)
                                    .padding(.top, 60)
                                } else {
                                    ForEach(filteredMaterials) { material in
                                        MaterialCard(material: material)
                                            .padding(.horizontal, 20)
                                    }
                                }
                            }
                            .padding(.bottom, 100)
                        }
                        .refreshable {
                            await loadMaterials()
                        }
                    }
                }
            }
            .navigationTitle("Study Materials")
            .navigationBarTitleDisplayMode(.large)
            .task {
                await loadMaterials()
            }
        }
    }

    private var filteredMaterials: [StudyMaterial] {
        if selectedCategory == .all {
            return materials
        }
        return materials.filter { $0.category == selectedCategory }
    }

    private func loadMaterials() async {
        isLoading = true
        defer { isLoading = false }

        try? await Task.sleep(nanoseconds: 500_000_000)

        await MainActor.run {
            self.materials = [
                StudyMaterial(id: "1", title: "Robbins Pathologic Basis of Disease", category: .textbooks, subject: "Pathology", author: "Kumar, Abbas, Aster", pages: 1400, lastAccessed: Date().addingTimeInterval(-86400*2), progress: 0.65, isFavorite: true),
                StudyMaterial(id: "2", title: "First Aid for USMLE Step 1", category: .textbooks, subject: "Comprehensive", author: "Tao Le, Vikas Bhushan", pages: 800, lastAccessed: Date().addingTimeInterval(-86400*1), progress: 0.42, isFavorite: true),
                StudyMaterial(id: "3", title: "Cardiology Lecture Notes - Dr. Smith", category: .notes, subject: "Cardiology", author: "Course Faculty", pages: 45, lastAccessed: Date().addingTimeInterval(-86400*5), progress: 1.0, isFavorite: false),
                StudyMaterial(id: "4", title: "Pharmacology Mechanisms - Video Series", category: .videos, subject: "Pharmacology", author: "Prof. Johnson", pages: 24, lastAccessed: Date().addingTimeInterval(-86400*3), progress: 0.75, isFavorite: true),
                StudyMaterial(id: "5", title: "Neurology Case Studies", category: .practice, subject: "Neurology", author: "Clinical Dept", pages: 120, lastAccessed: Date().addingTimeInterval(-86400*7), progress: 0.30, isFavorite: false),
                StudyMaterial(id: "6", title: "Anatomy Atlas - Netter", category: .textbooks, subject: "Anatomy", author: "Frank Netter", pages: 600, lastAccessed: Date().addingTimeInterval(-86400*10), progress: 0.80, isFavorite: true),
                StudyMaterial(id: "7", title: "Physiology Review Questions", category: .practice, subject: "Physiology", author: "Question Bank", pages: 500, lastAccessed: Date().addingTimeInterval(-86400*4), progress: 0.55, isFavorite: false),
                StudyMaterial(id: "8", title: "Histology Slides Collection", category: .videos, subject: "Pathology", author: "Lab Dept", pages: 200, lastAccessed: Date().addingTimeInterval(-86400*14), progress: 0.20, isFavorite: false),
            ]
        }
    }
}

// MARK: - Models

struct StudyMaterial: Identifiable {
    let id: String
    let title: String
    let category: LearnerMaterialsView.MaterialCategory
    let subject: String
    let author: String
    let pages: Int
    let lastAccessed: Date
    let progress: Double // 0.0 to 1.0
    let isFavorite: Bool
}

// MARK: - Views

struct CategoryChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline)
                .fontWeight(.semibold)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(isSelected ? Color.blue : Color(.systemBackground))
                .foregroundColor(isSelected ? .white : .primary)
                .cornerRadius(20)
                .shadow(color: isSelected ? .blue.opacity(0.3) : .black.opacity(0.05), radius: 4, x: 0, y: 2)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct MaterialCard: View {
    let material: StudyMaterial

    var body: some View {
        HStack(spacing: 16) {
            // Icon
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(categoryColor.opacity(0.15))
                    .frame(width: 56, height: 56)

                Image(systemName: categoryIcon)
                    .font(.title2)
                    .foregroundColor(categoryColor)
            }

            // Content
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(material.title)
                        .font(.headline)
                        .fontWeight(.bold)
                        .lineLimit(1)

                    Spacer()

                    if material.isFavorite {
                        Image(systemName: "heart.fill")
                            .font(.caption)
                            .foregroundColor(.pink)
                    }
                }

                Text(material.subject)
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                HStack(spacing: 12) {
                    Label("\(material.pages) pages", systemImage: "doc.text")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Label(material.author, systemImage: "person")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                // Progress Bar
                ProgressView(value: material.progress)
                    .progressViewStyle(LinearProgressViewStyle(tint: categoryColor))
                    .scaleEffect(y: 1.5)
            }

            Spacer()

            // Category badge
            Text(material.category.rawValue)
                .font(.caption)
                .fontWeight(.semibold)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(categoryColor.opacity(0.15))
                .foregroundColor(categoryColor)
                .cornerRadius(6)
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color(.separator).opacity(0.3), lineWidth: 0.5)
        )
    }

    private var categoryColor: Color {
        switch material.category {
        case .textbooks: return .blue
        case .notes: return .green
        case .videos: return .purple
        case .practice: return .orange
        case .all: return .gray
        }
    }

    private var categoryIcon: String {
        switch material.category {
        case .textbooks: return "book.fill"
        case .notes: return "doc.text.fill"
        case .videos: return "play.rectangle.fill"
        case .practice: return "checklist"
        case .all: return "square.grid.2x2.fill"
        }
    }
}
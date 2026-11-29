import SwiftUI

struct FacultyMaterialsView: View {
    @State private var materials: [FacultyMaterial] = []
    @State private var isLoading = true
    @State private var showUpload = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()

                if isLoading {
                    LoadingView(message: "Loading materials...")
                } else {
                    List {
                        if materials.isEmpty {
                            ContentUnavailableView(
                                "No Materials",
                                systemImage: "doc.text.magnifyingglass",
                                description: Text("Upload textbooks and reference materials for exam generation.")
                            )
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                        } else {
                            ForEach(materials) { material in
                                FacultyMaterialRow(material: material)
                                    .listRowBackground(Color.clear)
                                    .listRowSeparator(.hidden)
                                    .listRowInsets(EdgeInsets(top: 8, leading: 20, bottom: 8, trailing: 20))
                            }
                        }
                    }
                    .listStyle(.plain)
                    .refreshable {
                        await loadMaterials()
                    }
                }
            }
            .navigationTitle("Materials")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showUpload = true }) {
                        Image(systemName: "plus")
                            .font(.headline)
                    }
                }
            }
            .sheet(isPresented: $showUpload) {
                UploadMaterialView()
            }
            .task {
                await loadMaterials()
            }
        }
    }

    private func loadMaterials() async {
        isLoading = true
        defer { isLoading = false }

        try? await Task.sleep(nanoseconds: 500_000_000)

        await MainActor.run {
            self.materials = [
                FacultyMaterial(id: "1", title: "Braunwald's Heart Disease", category: .textbook, subject: "Cardiology", status: .processed, pages: 1800, uploadDate: Date().addingTimeInterval(-86400*30), size: "45 MB"),
                FacultyMaterial(id: "2", title: "ACC/AHA Guidelines 2024", category: .guideline, subject: "Cardiology", status: .processed, pages: 120, uploadDate: Date().addingTimeInterval(-86400*15), size: "8 MB"),
                FacultyMaterial(id: "3", title: "Adams & Victor's Neurology", category: .textbook, subject: "Neurology", status: .processing, pages: 1400, uploadDate: Date().addingTimeInterval(-86400*2), size: "62 MB"),
                FacultyMaterial(id: "4", title: "Goodman & Gilman Pharmacology", category: .textbook, subject: "Pharmacology", status: .processed, pages: 1600, uploadDate: Date().addingTimeInterval(-86400*60), size: "58 MB"),
                FacultyMaterial(id: "5", title: "Robbins Pathologic Basis", category: .textbook, subject: "Pathology", status: .processed, pages: 1400, uploadDate: Date().addingTimeInterval(-86400*90), size: "52 MB"),
            ]
        }
    }
}

struct FacultyMaterial: Identifiable {
    let id: String
    let title: String
    let category: MaterialCategory
    let subject: String
    let status: ProcessingStatus
    let pages: Int
    let uploadDate: Date
    let size: String

    enum MaterialCategory: String {
        case textbook = "Textbook"
        case guideline = "Guideline"
        case article = "Article"
        case video = "Video"
    }

    enum ProcessingStatus: String {
        case pending = "Pending"
        case processing = "Processing"
        case processed = "Ready"
        case failed = "Failed"
    }
}

struct FacultyMaterialRow: View {
    let material: FacultyMaterial

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(material.title)
                        .font(.headline)
                        .fontWeight(.bold)

                    Text(material.subject)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                Spacer()

                StatusBadge(status: material.status)
            }

            HStack(spacing: 16) {
                Label("\(material.pages) pages", systemImage: "doc.text")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Label(material.size, systemImage: "doc")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Label(material.category.rawValue, systemImage: categoryIcon)
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()

                Text(material.uploadDate.formatted(.dateTime.month(.abbreviated).day().year()))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.03), radius: 4, x: 0, y: 1)
    }

    private var categoryIcon: String {
        switch material.category {
        case .textbook: return "book.fill"
        case .guideline: return "doc.text.fill"
        case .article: return "doc.richtext.fill"
        case .video: return "play.rectangle.fill"
        }
    }
}

struct StatusBadge: View {
    let status: FacultyMaterial.ProcessingStatus

    var body: some View {
        Text(status.rawValue)
            .font(.system(size: 10))
            .fontWeight(.bold)
            .textCase(.uppercase)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(backgroundColor)
            .foregroundColor(foregroundColor)
            .cornerRadius(6)
    }

    private var backgroundColor: Color {
        switch status {
        case .processed: return .green.opacity(0.15)
        case .processing: return .blue.opacity(0.15)
        case .pending: return .orange.opacity(0.15)
        case .failed: return .red.opacity(0.15)
        }
    }

    private var foregroundColor: Color {
        switch status {
        case .processed: return .green
        case .processing: return .blue
        case .pending: return .orange
        case .failed: return .red
        }
    }
}

struct UploadMaterialView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var subject = ""
    @State private var category = FacultyMaterial.MaterialCategory.textbook
    @State private var fileSelected = false
    @State private var isUploading = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Material Details") {
                    TextField("Title", text: $title)
                    TextField("Subject", text: $subject)

                    Picker("Category", selection: $category) {
                        ForEach([FacultyMaterial.MaterialCategory.textbook, .guideline, .article, .video], id: \.self) { cat in
                            Text(cat.rawValue).tag(cat)
                        }
                    }
                }

                Section("File") {
                    Button(action: {
                        // Open file picker
                        fileSelected = true
                    }) {
                        HStack {
                            Image(systemName: "doc.badge.plus")
                                .foregroundColor(.blue)
                            Text(fileSelected ? "PDF Selected" : "Choose PDF File")
                                .foregroundColor(fileSelected ? .primary : .blue)
                            Spacer()
                        }
                    }

                    if fileSelected {
                        Text("Selected: textbook.pdf (45 MB)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                Section {
                    Text("Uploaded materials are processed for AI-powered exam generation. Processing time depends on file size.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("Upload Material")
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
                    .disabled(title.isEmpty || subject.isEmpty || !fileSelected || isUploading)
                }
            }
        }
    }
}
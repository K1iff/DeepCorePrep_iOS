import SwiftUI

struct AdminRAGView: View {
    @State private var documents: [RAGDocument] = []
    @State private var isLoading = true
    @State private var showUpload = false
    @State private var selectedDocument: RAGDocument? = nil

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()

                if isLoading {
                    LoadingView(message: "Loading RAG documents...")
                } else {
                    List {
                        Section {
                            ForEach(documents) { document in
                                RAGDocumentRow(document: document)
                                    .onTapGesture {
                                        selectedDocument = document
                                    }
                            }
                            .onDelete(perform: deleteDocuments)
                        }

                        if documents.isEmpty {
                            ContentUnavailableView(
                                "No Documents",
                                systemImage: "doc.text.magnifyingglass",
                                description: Text("Upload textbooks and reference materials for AI-powered exam generation.")
                            )
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                        }
                    }
                    .listStyle(.insetGrouped)
                    .refreshable {
                        await loadDocuments()
                    }
                }
            }
            .navigationTitle("RAG Documents")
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
                UploadRAGDocumentView()
            }
            .sheet(item: $selectedDocument) { document in
                RAGDocumentDetailView(document: document)
            }
            .task {
                await loadDocuments()
            }
        }
    }

    private func loadDocuments() async {
        isLoading = true
        defer { isLoading = false }

        try? await Task.sleep(nanoseconds: 500_000_000)

        await MainActor.run {
            self.documents = [
                RAGDocument(id: "1", title: "Braunwald's Heart Disease", subject: "Cardiology", status: .ready, chunks: 1,247, size: "45 MB", uploadDate: Date().addingTimeInterval(-86400*30), lastUsed: Date().addingTimeInterval(-86400*2)),
                RAGDocument(id: "2", title: "ACC/AHA Guidelines 2024", subject: "Cardiology", status: .ready, chunks: 89, size: "8 MB", uploadDate: Date().addingTimeInterval(-86400*15), lastUsed: Date().addingTimeInterval(-86400*5)),
                RAGDocument(id: "3", title: "Adams & Victor's Neurology", subject: "Neurology", status: .processing, chunks: 0, size: "62 MB", uploadDate: Date().addingTimeInterval(-86400*2), lastUsed: nil),
                RAGDocument(id: "4", title: "Goodman & Gilman Pharmacology", subject: "Pharmacology", status: .ready, chunks: 2,156, size: "58 MB", uploadDate: Date().addingTimeInterval(-86400*60), lastUsed: Date().addingTimeInterval(-86400*10)),
                RAGDocument(id: "5", title: "Robbins Pathologic Basis", subject: "Pathology", status: .ready, chunks: 1,834, size: "52 MB", uploadDate: Date().addingTimeInterval(-86400*90), lastUsed: Date().addingTimeInterval(-86400*20)),
            ]
        }
    }

    private func deleteDocuments(at offsets: IndexSet) {
        documents.remove(atOffsets: offsets)
    }
}

struct RAGDocument: Identifiable {
    let id: String
    let title: String
    let subject: String
    let status: ProcessingStatus
    let chunks: Int
    let size: String
    let uploadDate: Date
    let lastUsed: Date?

    enum ProcessingStatus: String {
        case pending = "Pending"
        case processing = "Processing"
        case ready = "Ready"
        case failed = "Failed"
    }
}

struct RAGDocumentRow: View {
    let document: RAGDocument

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(document.title)
                        .font(.headline)
                        .fontWeight(.bold)

                    Text(document.subject)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                Spacer()

                StatusBadge(status: document.status)
            }

            HStack(spacing: 16) {
                if document.status == .ready {
                    Label("\(formatNumber(document.chunks)) chunks", systemImage: "square.grid.3x3")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Label(document.size, systemImage: "doc")
                    .font(.caption)
                    .foregroundColor(.secondary)

                if let lastUsed = document.lastUsed {
                    Label("Used \(lastUsed.formatted(.relative(presentation: .named)))", systemImage: "clock.arrow.circlepath")
                        .font(.caption)
                        .foregroundColor(.blue)
                }
            }

            HStack {
                Text("Uploaded \(document.uploadDate.formatted(.dateTime.month(.abbreviated).day().year()))")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.tertiaryLabel)
            }
        }
        .padding(.vertical, 4)
    }

    private func formatNumber(_ number: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        return formatter.string(from: NSNumber(value: number)) ?? "\(number)"
    }
}

struct StatusBadge: View {
    let status: RAGDocument.ProcessingStatus

    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(statusColor)
                .frame(width: 6, height: 6)

            Text(status.rawValue)
                .font(.system(size: 10))
                .fontWeight(.bold)
                .textCase(.uppercase)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(statusColor.opacity(0.15))
        .foregroundColor(statusColor)
        .cornerRadius(6)
    }

    private var statusColor: Color {
        switch status {
        case .ready: return .green
        case .processing: return .blue
        case .pending: return .orange
        case .failed: return .red
        }
    }
}

struct RAGDocumentDetailView: View {
    let document: RAGDocument
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Header
                    VStack(alignment: .leading, spacing: 8) {
                        Text(document.title)
                            .font(.title)
                            .fontWeight(.bold)

                        HStack {
                            Text(document.subject)
                                .font(.headline)
                                .foregroundColor(.secondary)

                            StatusBadge(status: document.status)
                        }
                    }
                    .padding(.horizontal, 20)

                    // Stats
                    HStack(spacing: 0) {
                        DetailStatCard(value: document.size, label: "File Size")
                        Divider().frame(height: 60)
                        DetailStatCard(value: document.status == .ready ? "\(formatNumber(document.chunks))" : "—", label: "Chunks")
                        Divider().frame(height: 60)
                        DetailStatCard(value: document.lastUsed?.formatted(.relative(presentation: .named)) ?? "Never", label: "Last Used")
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
                    .background(Color(.systemBackground))
                    .cornerRadius(16)
                    .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
                    .padding(.horizontal, 20)

                    // Details
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Details")
                            .font(.headline)
                            .fontWeight(.bold)
                            .padding(.horizontal, 20)

                        DetailRow(label: "Upload Date", value: document.uploadDate.formatted(.dateTime.month(.wide).day().year().hour().minute()))
                        DetailRow(label: "Subject", value: document.subject)
                        DetailRow(label: "Processing Status", value: document.status.rawValue)
                        if document.status == .ready {
                            DetailRow(label: "Vector Chunks", value: "\(formatNumber(document.chunks))")
                            DetailRow(label: "Embedding Model", value: "text-embedding-3-large")
                            DetailRow(label: "Chunk Size", value: "1000 tokens")
                            DetailRow(label: "Overlap", value: "200 tokens")
                        }
                    }
                    .padding(.horizontal, 20)

                    // Actions
                    VStack(spacing: 12) {
                        if document.status == .ready {
                            Button(action: { /* Re-process */ }) {
                                Text("Re-process Document")
                                    .font(.headline)
                                    .fontWeight(.semibold)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 16)
                                    .background(Color.blue)
                                    .foregroundColor(.white)
                                    .cornerRadius(12)
                            }

                            Button(action: { /* Delete */ }) {
                                Text("Delete Document")
                                    .font(.headline)
                                    .fontWeight(.semibold)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 16)
                                    .background(Color.red.opacity(0.15))
                                    .foregroundColor(.red)
                                    .cornerRadius(12)
                            }
                        } else if document.status == .processing {
                            Button(action: { /* Retry */ }) {
                                Text("Retry Processing")
                                    .font(.headline)
                                    .fontWeight(.semibold)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 16)
                                    .background(Color.orange)
                                    .foregroundColor(.white)
                                    .cornerRadius(12)
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                }
                .padding(.vertical, 20)
            }
            .navigationTitle("Document Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func formatNumber(_ number: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        return formatter.string(from: NSNumber(value: number)) ?? "\(number)"
    }
}

struct DetailStatCard: View {
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .minimumScaleFactor(0.7)
                .lineLimit(1)

            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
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

struct UploadRAGDocumentView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var subject = ""
    @State private var fileSelected = false
    @State private var isUploading = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Document Details") {
                    TextField("Title", text: $title)
                    TextField("Subject", text: $subject)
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
                        Text("Selected: textbook.pdf (45 MB)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                Section("Processing") {
                    Text("Documents are chunked, embedded, and indexed for semantic search. Processing typically takes 2-5 minutes depending on size.")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Text("Supported: PDF files up to 100 MB")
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
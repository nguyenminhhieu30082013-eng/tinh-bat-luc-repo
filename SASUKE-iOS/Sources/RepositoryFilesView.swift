import SwiftUI

private struct RepositoryFile: Decodable, Identifiable {
    let name: String
    let path: String
    let type: String
    let size: Int
    let html_url: URL?
    let download_url: URL?

    var id: String { path }

    enum CodingKeys: String, CodingKey {
        case name, path, type, size, html_url, download_url
    }
}

private struct RepositoryFolder {
    let title: String
    let endpoint: URL
    let allowedNames: Set<String>
    let kind: String
}

struct RepositoryFilesView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var files: [RepositoryFile] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    private let purple = Color(red: 0.66, green: 0.33, blue: 0.97)

    private let folders: [RepositoryFolder] = [
        RepositoryFolder(
            title: "GIAO DIỆN 3105",
            endpoint: URL(string: "https://api.github.com/repos/nguyenminhhieu30082013-eng/3105/contents/ThreeOneOSFive/views")!,
            allowedNames: ["DesignSystem.swift", "LogView.swift", "OnboardingView.swift", "SettingsView.swift", "RepositoryHomeView.swift", "RepositorySourcesView.swift"],
            kind: "source"
        ),
        RepositoryFolder(
            title: "HELPERS AN TOÀN",
            endpoint: URL(string: "https://api.github.com/repos/nguyenminhhieu30082013-eng/3105/contents/ThreeOneOSFive/helpers")!,
            allowedNames: ["AppTabNavigationState.swift", "Localization.swift", "RepositoryPresentationSupport.swift", "SupportPolicy.swift", "FileBrowserMetadata.swift", "ContainerIdentityResolver.swift", "CleanerCatalog.swift"],
            kind: "source"
        ),
        RepositoryFolder(
            title: "TÀI LIỆU",
            endpoint: URL(string: "https://api.github.com/repos/nguyenminhhieu30082013-eng/3105/contents/docs")!,
            allowedNames: ["README.vi.md", "REPOSITORY_GUIDE.vi.md", "CHANGELOG.md", "THIRD_PARTY_NOTICES.md"],
            kind: "document"
        )
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                LinearGradient(
                    colors: [Color.purple.opacity(0.22), .black, .black],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ).ignoresSafeArea()

                Group {
                    if isLoading && files.isEmpty {
                        ProgressView("Đang tải mã nguồn 3105...")
                            .tint(.purple)
                            .foregroundStyle(.white)
                    } else if let errorMessage, files.isEmpty {
                        ContentUnavailableView(
                            "Không tải được thư viện",
                            systemImage: "wifi.exclamationmark",
                            description: Text(errorMessage)
                        )
                        .foregroundStyle(.white)
                    } else {
                        List {
                            Section {
                                VStack(alignment: .leading, spacing: 7) {
                                    Text("THƯ VIỆN MÃ NGUỒN 3105")
                                        .font(.system(size: 12, weight: .heavy))
                                        .tracking(2)
                                        .foregroundStyle(.purple)
                                    Text("Mã Swift và tài liệu được chọn từ repository 3105. Chạm vào tệp để đọc nội dung ngay trong SASUKE.")
                                        .font(.system(size: 13))
                                        .foregroundStyle(.white.opacity(0.72))
                                    Text("Chế độ chỉ đọc: mã nguồn được hiển thị như văn bản, không biên dịch hoặc thực thi trong SASUKE. Các module exploit/kernel, né phát hiện và patch tác động ứng dụng khác không được đưa vào.")
                                        .font(.system(size: 11))
                                        .foregroundStyle(.white.opacity(0.5))
                                }
                                .padding(.vertical, 6)
                                .listRowBackground(Color.white.opacity(0.06))
                            }

                            ForEach(folders, id: \.title) { folder in
                                let folderFiles = files.filter { $0.path.hasPrefix(folder.endpoint.path.replacingOccurrences(of: "/repos/nguyenminhhieu30082013-eng/3105/contents", with: "")) }
                                if !folderFiles.isEmpty {
                                    Section(folder.title) {
                                        ForEach(folderFiles) { file in
                                            NavigationLink {
                                                RepositorySourceDetailView(file: file, purple: purple)
                                            } label: {
                                                HStack(spacing: 12) {
                                                    Image(systemName: folder.kind == "source" ? "chevron.left.forwardslash.chevron.right" : "doc.text.fill")
                                                        .font(.system(size: 18))
                                                        .foregroundStyle(purple)
                                                        .frame(width: 32)
                                                    VStack(alignment: .leading, spacing: 4) {
                                                        Text(file.name)
                                                            .font(.system(size: 13, weight: .semibold))
                                                            .foregroundStyle(.white)
                                                        Text(file.path)
                                                            .font(.system(size: 10))
                                                            .foregroundStyle(.white.opacity(0.52))
                                                            .lineLimit(1)
                                                    }
                                                    Spacer()
                                                    Text(ByteCountFormatter.string(fromByteCount: Int64(file.size), countStyle: .file))
                                                        .font(.system(size: 10, weight: .medium))
                                                        .foregroundStyle(.white.opacity(0.55))
                                                }
                                                .padding(.vertical, 4)
                                            }
                                            .listRowBackground(Color.white.opacity(0.06))
                                        }
                                    }
                                }
                            }
                        }
                        .scrollContentBackground(.hidden)
                        .tint(.purple)
                    }
                }
            }
            .navigationTitle("Mã nguồn 3105")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Đóng") { dismiss() }
                        .foregroundStyle(.white)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await loadFiles() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .foregroundStyle(.white)
                    .disabled(isLoading)
                }
            }
            .task {
                if files.isEmpty { await loadFiles() }
            }
        }
    }

    @MainActor
    private func loadFiles() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            var collected: [RepositoryFile] = []
            for folder in folders {
                var request = URLRequest(url: folder.endpoint)
                request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
                request.setValue("SASUKE-iOS", forHTTPHeaderField: "User-Agent")
                request.timeoutInterval = 20

                let (data, response) = try await URLSession.shared.data(for: request)
                guard let http = response as? HTTPURLResponse,
                      (200...299).contains(http.statusCode) else {
                    throw URLError(.badServerResponse)
                }

                let entries = try JSONDecoder().decode([RepositoryFile].self, from: data)
                collected.append(contentsOf: entries.filter {
                    $0.type == "file" && folder.allowedNames.contains($0.name)
                })
            }

            files = collected.sorted { $0.path.localizedCaseInsensitiveCompare($1.path) == .orderedAscending }
            if files.isEmpty { errorMessage = "Repository hiện chưa trả về các tệp nguồn được hỗ trợ." }
        } catch {
            errorMessage = "Kiểm tra kết nối mạng hoặc thử tải lại sau."
        }
    }
}

private struct RepositorySourceDetailView: View {
    let file: RepositoryFile
    let purple: Color
    @State private var sourceText = ""
    @State private var isLoading = true
    @State private var errorMessage: String?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if isLoading {
                ProgressView("Đang tải nội dung tệp...")
                    .tint(.purple)
                    .foregroundStyle(.white)
            } else if let errorMessage {
                ContentUnavailableView("Không đọc được tệp", systemImage: "doc.questionmark", description: Text(errorMessage))
                    .foregroundStyle(.white)
            } else {
                ScrollView([.vertical, .horizontal]) {
                    Text(sourceText)
                        .font(.system(size: 11, weight: .regular, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.88))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14)
                }
            }
        }
        .navigationTitle(file.name)
        .navigationBarTitleDisplayMode(.inline)
        .task { await loadSource() }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if let htmlURL = file.html_url {
                    Link(destination: htmlURL) {
                        Image(systemName: "arrow.up.right.square")
                    }
                    .tint(purple)
                }
            }
        }
    }

    @MainActor
    private func loadSource() async {
        guard let url = file.download_url else {
            errorMessage = "Không có đường dẫn đọc tệp."
            isLoading = false
            return
        }
        do {
            var request = URLRequest(url: url)
            request.setValue("SASUKE-iOS", forHTTPHeaderField: "User-Agent")
            request.timeoutInterval = 20
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse,
                  (200...299).contains(http.statusCode),
                  let text = String(data: data, encoding: .utf8) else {
                throw URLError(.badServerResponse)
            }
            sourceText = text
        } catch {
            errorMessage = "Kiểm tra kết nối mạng rồi thử mở lại tệp."
        }
        isLoading = false
    }
}

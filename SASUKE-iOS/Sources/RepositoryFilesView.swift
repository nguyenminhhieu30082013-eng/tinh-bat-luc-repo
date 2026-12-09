import SwiftUI

private struct RepositoryFile: Decodable, Identifiable {
    let name: String
    let path: String
    let type: String
    let size: Int
    let html_url: URL

    var id: String { path }

    enum CodingKeys: String, CodingKey {
        case name, path, type, size
        case html_url
    }
}

struct RepositoryFilesView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var files: [RepositoryFile] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    private let purple = Color(red: 0.66, green: 0.33, blue: 0.97)

    private let endpoints = [
        URL(string: "https://api.github.com/repos/nguyenminhhieu30082013-eng/3105/contents")!,
        URL(string: "https://api.github.com/repos/nguyenminhhieu30082013-eng/3105/contents/docs")!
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
                        ProgressView("Đang tải danh sách tệp...")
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
                                    Text("THƯ VIỆN 3105")
                                        .font(.system(size: 12, weight: .heavy))
                                        .tracking(2)
                                        .foregroundStyle(.purple)
                                    Text("Tài liệu và thông tin công khai từ repository 3105.")
                                        .font(.system(size: 13))
                                        .foregroundStyle(.white.opacity(0.72))
                                    Text("Chỉ hiển thị tài liệu Markdown; không tải hoặc chạy mã thực thi và gói patch.")
                                        .font(.system(size: 11))
                                        .foregroundStyle(.white.opacity(0.5))
                                }
                                .padding(.vertical, 6)
                                .listRowBackground(Color.white.opacity(0.06))
                            }

                            Section("TÀI LIỆU") {
                                ForEach(files) { file in
                                    Link(destination: file.html_url) {
                                        HStack(spacing: 12) {
                                            Image(systemName: "doc.text.fill")
                                                .font(.system(size: 20))
                                                .foregroundStyle(purple)
                                                .frame(width: 34)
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
                                            Image(systemName: "arrow.up.right")
                                                .font(.system(size: 10, weight: .bold))
                                                .foregroundStyle(.purple)
                                        }
                                        .padding(.vertical, 5)
                                    }
                                    .listRowBackground(Color.white.opacity(0.06))
                                }
                            }
                        }
                        .scrollContentBackground(.hidden)
                        .tint(.purple)
                    }
                }
            }
            .navigationTitle("Tệp từ repo 3105")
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
            for endpoint in endpoints {
                var request = URLRequest(url: endpoint)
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
                    $0.type == "file" && $0.name.lowercased().hasSuffix(".md")
                })
            }

            files = Array(Dictionary(grouping: collected, by: \.path).values.compactMap(\.first))
                .sorted { $0.path.localizedCaseInsensitiveCompare($1.path) == .orderedAscending }
            if files.isEmpty { errorMessage = "Repo hiện chưa có tài liệu Markdown trong các thư mục được hỗ trợ." }
        } catch {
            errorMessage = "Kiểm tra kết nối mạng hoặc thử tải lại sau."
        }
    }
}

import SwiftUI
import CryptoKit
import UniformTypeIdentifiers

private struct ThreeOneFiveEntry: Decodable, Identifiable {
    let path: String
    let type: String
    let size: Int?
    var id: String { path }
}

struct ThreeOneFivePatchCenterView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("sasuke.ffvn.aimco.ui") private var aimCoEnabled = false
    @AppStorage("sasuke.ffvn.aimlock.ui") private var aimLockEnabled = false
    @AppStorage("sasuke.ffvn.aimhead.ui") private var aimHeadEnabled = false
    @State private var entries: [ThreeOneFiveEntry] = []
    @State private var detail = ""
    @State private var loading = false
    @State private var error: String?
    @State private var applied = UserDefaults.standard.bool(forKey: "sasuke.3105.safePatch.enabled")
    @State private var previousValue: Bool?
    @State private var status = "Các hồ sơ chỉ điều khiển trạng thái nội bộ của SASUKE."
    @State private var showFileImporter = false
    @State private var importedReport = ""
    private let purple = Color(red: 0.66, green: 0.33, blue: 0.97)
    private let treeURL = URL(string: "https://api.github.com/repos/nguyenminhhieu30082013-eng/3105/git/trees/main?recursive=1")!

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                LinearGradient(colors: [.purple.opacity(0.2), .black], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
                List {
                    Section {
                        VStack(alignment: .leading, spacing: 7) {
                            Text("3105 • PATCH CENTER").font(.system(size: 12, weight: .heavy)).tracking(1.8).foregroundStyle(purple)
                            Text("Trung tâm đọc danh mục, tài liệu và metadata. Không tải/chạy payload, không sửa dữ liệu Free Fire hoặc ứng dụng khác.")
                                .font(.system(size: 12)).foregroundStyle(.white.opacity(0.72))
                        }.padding(.vertical, 6).listRowBackground(Color.white.opacity(0.06))
                    }
                    Section("HỒ SƠ CHỨC NĂNG TRONG SASUKE") {
                        profileToggle("AIM CỔ", description: "Bật/tắt hồ sơ cấu hình nội bộ.", value: $aimCoEnabled)
                        profileToggle("AIMLOCK", description: "Bật/tắt hồ sơ cấu hình nội bộ.", value: $aimLockEnabled)
                        profileToggle("AIMHEAD", description: "Bật/tắt hồ sơ cấu hình nội bộ.", value: $aimHeadEnabled)
                        Text(status).font(.system(size: 11)).foregroundStyle(purple).listRowBackground(Color.white.opacity(0.06))
                        Text("Trạng thái bật sẽ đồng bộ với công tắc tương ứng ở màn hình FF VN. Đây không phải chức năng tác động vào game.")
                            .font(.system(size: 10)).foregroundStyle(.white.opacity(0.58)).listRowBackground(Color.white.opacity(0.06))
                    }
                    Section("CẤU HÌNH MẪU 3105") {
                        Toggle(isOn: Binding(get: { applied }, set: { setSafePatch($0) })) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Bật cấu hình mẫu 3105").foregroundStyle(.white)
                                Text("Lưu trạng thái trong sandbox riêng của SASUKE.")
                                    .font(.system(size: 10)).foregroundStyle(.white.opacity(0.58))
                            }
                        }.tint(purple).listRowBackground(Color.white.opacity(0.06))
                        Text(applied ? "Đã bật cấu hình mẫu trong SASUKE." : "Cấu hình mẫu đang tắt.")
                            .font(.system(size: 11)).foregroundStyle(purple).listRowBackground(Color.white.opacity(0.06))
                    }
                    Section("ĐỌC TỆP DO BẠN CUNG CẤP") {
                        Text("Chọn tệp đã xuất/chia sẻ vào ứng dụng Tệp. SASUKE chỉ đọc metadata và tính SHA-256; không thể tự mở sandbox của Free Fire hoặc ghi ngược dữ liệu vào game.")
                            .font(.system(size: 11)).foregroundStyle(.white.opacity(0.68))
                            .listRowBackground(Color.white.opacity(0.06))
                        Button {
                            showFileImporter = true
                        } label: {
                            Label("Chọn tệp để phân tích", systemImage: "doc.badge.magnifyingglass")
                                .font(.system(size: 13, weight: .semibold))
                        }.tint(purple).listRowBackground(Color.white.opacity(0.06))
                        if !importedReport.isEmpty {
                            Text(importedReport)
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.86))
                                .textSelection(.enabled)
                                .listRowBackground(Color.white.opacity(0.06))
                        }
                    }
                    Section("MÃ NGUỒN / TÀI LIỆU ĐƯỢC HỖ TRỢ") {
                        if loading && entries.isEmpty { ProgressView().tint(purple).listRowBackground(Color.white.opacity(0.06)) }
                        if let error { Text(error).foregroundStyle(.orange).listRowBackground(Color.white.opacity(0.06)) }
                        ForEach(entries) { entry in
                            Button { Task { await loadDetail(entry) } } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: entry.path.hasSuffix(".md") ? "doc.text" : "shippingbox").foregroundStyle(purple)
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(URL(fileURLWithPath: entry.path).lastPathComponent).foregroundStyle(.white).font(.system(size: 12, weight: .semibold))
                                        Text(entry.path).foregroundStyle(.white.opacity(0.48)).font(.system(size: 9)).lineLimit(1)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right").foregroundStyle(.white.opacity(0.5)).font(.caption)
                                }
                            }.listRowBackground(Color.white.opacity(0.06))
                        }
                    }
                    if !detail.isEmpty {
                        Section("CHI TIẾT") {
                            Text(detail).font(.system(size: 11, design: .monospaced)).foregroundStyle(.white.opacity(0.8)).textSelection(.enabled)
                                .listRowBackground(Color.white.opacity(0.06))
                        }
                    }
                }.scrollContentBackground(.hidden)
            }
            .navigationTitle("3105 Patch Center").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Đóng") { dismiss() }.foregroundStyle(.white) }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { Task { await loadCatalog() } } label: { Image(systemName: "arrow.clockwise") }.foregroundStyle(.white).disabled(loading)
                }
            }
            .fileImporter(isPresented: $showFileImporter, allowedContentTypes: [.data, .item], allowsMultipleSelection: false) { result in
                analyzeSelectedFile(result)
            }
            .task { if entries.isEmpty { await loadCatalog() } }
        }.tint(purple)
    }

    private func profileToggle(_ title: String, description: String, value: Binding<Bool>) -> some View {
        Toggle(isOn: value) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).foregroundStyle(.white)
                Text(description).font(.system(size: 10)).foregroundStyle(.white.opacity(0.58))
            }
        }
        .tint(purple)
        .onChange(of: value.wrappedValue) { _, enabled in
            status = "\(title): hồ sơ nội bộ đã \(enabled ? "bật" : "tắt")."
        }
        .listRowBackground(Color.white.opacity(0.06))
    }

    @MainActor private func loadCatalog() async {
        guard !loading else { return }
        loading = true; error = nil
        defer { loading = false }
        do {
            var request = URLRequest(url: treeURL)
            request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
            request.setValue("SASUKE-iOS", forHTTPHeaderField: "User-Agent")
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse).map({ (200...299).contains($0.statusCode) }) == true else { throw URLError(.badServerResponse) }
            struct Tree: Decodable { let tree: [ThreeOneFiveEntry] }
            let tree = try JSONDecoder().decode(Tree.self, from: data)
            entries = tree.tree.filter { item in
                item.type == "blob" && (
                    item.path.hasPrefix("docs/") && item.path.lowercased().hasSuffix(".md") ||
                    item.path.hasPrefix("ThreeOneOSFive/helpers/") && ["PackageRepositoryModels.swift", "PackageRepositoryStore.swift", "PatchProjectModels.swift", "PatchProjectStore.swift", "PatchDraftService.swift", "PatchPackageCodec.swift"].contains(URL(fileURLWithPath: item.path).lastPathComponent)
                )
            }.sorted { $0.path < $1.path }
        } catch { self.error = "Không tải được danh mục 3105. Hãy kiểm tra mạng rồi thử lại." }
    }

    @MainActor private func loadDetail(_ entry: ThreeOneFiveEntry) async {
        guard entry.path.hasSuffix(".md") else {
            detail = "Tệp mã nguồn: \(entry.path)\nKích thước: \(entry.size ?? 0) bytes\n\nĐây là metadata/danh mục; mã nguồn không được biên dịch hoặc thực thi trong SASUKE."
            return
        }
        do {
            let url = URL(string: "https://raw.githubusercontent.com/nguyenminhhieu30082013-eng/3105/main/\(entry.path)")!
            let (data, _) = try await URLSession.shared.data(from: url)
            detail = String(decoding: data.prefix(24000), as: UTF8.self)
        } catch { detail = "Không đọc được tài liệu này. Vui lòng thử lại." }
    }

    private func analyzeSelectedFile(_ result: Result<[URL], Error>) {
        do {
            guard let url = try result.get().first else { return }
            let hasAccess = url.startAccessingSecurityScopedResource()
            defer { if hasAccess { url.stopAccessingSecurityScopedResource() } }

            let values = try url.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey])
            guard values.isRegularFile == true else {
                importedReport = "Không hợp lệ: mục đã chọn không phải tệp."
                return
            }
            let size = values.fileSize ?? 0
            guard size <= 100 * 1024 * 1024 else {
                importedReport = "Tệp quá lớn (giới hạn 100 MB)."
                return
            }

            let data = try Data(contentsOf: url, options: .mappedIfSafe)
            let digest = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
            let ext = url.pathExtension.isEmpty ? "(không có)" : url.pathExtension
            importedReport = """
            TÊN: \(url.lastPathComponent)
            ĐỊNH DẠNG: \(ext)
            DUNG LƯỢNG: \(size) bytes
            SHA-256: \(digest)
            KẾT QUẢ: Đọc tệp thành công.
            PHẠM VI: Chỉ phân tích tệp đã chọn; không sửa hoặc nạp vào Free Fire.
            """
            status = "Đã đọc metadata và tạo SHA-256 cho tệp được chọn."
        } catch {
            importedReport = "Không đọc được tệp: \(error.localizedDescription)"
        }
    }

    private func setSafePatch(_ enabled: Bool) {
        let defaults = UserDefaults.standard
        let key = "sasuke.3105.safePatch.enabled"
        if enabled {
            if previousValue == nil { previousValue = defaults.object(forKey: key) as? Bool }
            defaults.set(true, forKey: key)
            applied = true
        } else {
            if let previousValue { defaults.set(previousValue, forKey: key) }
            else { defaults.removeObject(forKey: key) }
            previousValue = nil
            applied = false
        }
    }
}

import SwiftUI

private struct ThreeOneFiveEntry: Decodable, Identifiable {
    let path: String
    let type: String
    let size: Int?
    var id: String { path }
}

struct ThreeOneFivePatchCenterView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var entries: [ThreeOneFiveEntry] = []
    @State private var selected: ThreeOneFiveEntry?
    @State private var detail = ""
    @State private var loading = false
    @State private var error: String?
    @State private var applied = UserDefaults.standard.bool(forKey: "sasuke.3105.safePatch.enabled")
    @State private var previousValue: Bool?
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
                            Text("Đã kết nối kho mã nguồn 3105. Trung tâm này đọc danh mục, tài liệu và metadata; không tải/chạy payload hoặc sửa dữ liệu ứng dụng khác.")
                                .font(.system(size: 12)).foregroundStyle(.white.opacity(0.72))
                        }.padding(.vertical, 6).listRowBackground(Color.white.opacity(0.06))
                    }
                    Section("PATCH AN TOÀN TRONG SASUKE") {
                        Toggle(isOn: Binding(get: { applied }, set: { setSafePatch($0) })) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Bật cấu hình mẫu 3105").foregroundStyle(.white)
                                Text("Ghi trạng thái vào UserDefaults riêng của SASUKE; tắt sẽ khôi phục giá trị trước đó.")
                                    .font(.system(size: 10)).foregroundStyle(.white.opacity(0.58))
                            }
                        }.tint(purple).listRowBackground(Color.white.opacity(0.06))
                        Text(applied ? "Đã áp dụng trong sandbox SASUKE." : "Chưa áp dụng.")
                            .font(.system(size: 11)).foregroundStyle(purple).listRowBackground(Color.white.opacity(0.06))
                    }
                    Section("MÃ NGUỒN / TÀI LIỆU ĐƯỢC HỖ TRỢ") {
                        if loading && entries.isEmpty { ProgressView().tint(purple).listRowBackground(Color.white.opacity(0.06)) }
                        if let error { Text(error).foregroundStyle(.orange).listRowBackground(Color.white.opacity(0.06)) }
                        ForEach(entries) { entry in
                            Button { Task { await loadDetail(entry) } } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: entry.path.hasSuffix(".md") ? "doc.text" : "shippingbox")
                                        .foregroundStyle(purple)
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
            .task { if entries.isEmpty { await loadCatalog() } }
        }.tint(purple)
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
        selected = entry
        guard entry.path.hasSuffix(".md") else {
            detail = "Tệp mã nguồn: \(entry.path)\nKích thước: \(entry.size ?? 0) bytes\n\nĐã nhận diện metadata của thành phần 3105. Mã nguồn được giữ ở chế độ xem danh mục, không biên dịch hoặc thực thi trong SASUKE."
            return
        }
        do {
            let url = URL(string: "https://raw.githubusercontent.com/nguyenminhhieu30082013-eng/3105/main/\(entry.path)")!
            let (data, _) = try await URLSession.shared.data(from: url)
            detail = String(decoding: data.prefix(24000), as: UTF8.self)
        } catch { detail = "Không đọc được tài liệu này. Vui lòng thử lại." }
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

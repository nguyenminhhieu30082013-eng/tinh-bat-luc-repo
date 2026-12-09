import SwiftUI

private let keyAPI = URL(string: "https://tinhbatluc-key.hk5ypn8wvy-437.workers.dev/api/verify")!
private let manifestURL = URL(string: "https://raw.githubusercontent.com/nguyenminhhieu30082013-eng/tinh-bat-luc-repo/main/repo.json")!

struct SupportedOS: Decodable {
    let minimum: String?
    let maximum: String?
}

struct RepoManifest: Decodable {
    let name: String?
    let description: String?
    let packages: [PatchPackage]
}

struct PatchPackage: Decodable, Identifiable {
    let identifier: String
    let name: String
    let version: String?
    let summary: String?
    let category: String?
    let author: String?
    let supportedOS: [SupportedOS]?

    var id: String { identifier }

    var symbolName: String {
        let key = identifier.lowercased()
        if key.contains("head") { return "scope" }
        if key.contains("body") { return "figure.stand" }
        if key.contains("lock") { return "lock.fill" }
        if key.contains("chap") || key.contains("antiban") { return "shield.lefthalf.filled" }
        if (category ?? "").uppercased() == "ANTIBAN" { return "shield.lefthalf.filled" }
        return "eye.fill"
    }

    var osCompatibility: String? {
        guard let first = supportedOS?.first else { return nil }
        if let min = first.minimum, let max = first.maximum {
            return "iOS \(min) – \(max)"
        }
        if let min = first.minimum { return "iOS \(min)+" }
        return nil
    }
}

struct KeyResponse: Decodable {
    let ok: Bool
    let message: String?
}

struct KeyErrorResponse: Decodable {
    let ok: Bool?
    let message: String?
}

@MainActor
final class SASUKEModel: ObservableObject {
    @Published var key = ""
    @Published var authenticated = false
    @Published var loading = false
    @Published var loadingCatalog = false
    @Published var message = ""
    @Published var packages: [PatchPackage] = []
    @Published var selectedCategory = "AIM"

    func verifyKey() async {
        let trimmedKey = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKey.isEmpty else {
            message = "Vui lòng nhập KEY."
            return
        }

        loading = true
        defer { loading = false }

        do {
            var request = URLRequest(url: keyAPI)
            request.httpMethod = "POST"
            request.timeoutInterval = 20
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.setValue("application/json", forHTTPHeaderField: "Accept")
            request.httpBody = try JSONSerialization.data(withJSONObject: ["key": trimmedKey])

            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                message = "Phản hồi máy chủ không hợp lệ."
                return
            }
            guard (200...299).contains(http.statusCode) else {
                let serverMessage = (try? JSONDecoder().decode(KeyErrorResponse.self, from: data).message)
                    ?? String(data: data, encoding: .utf8)
                authenticated = false
                let detail = serverMessage?.trimmingCharacters(in: .whitespacesAndNewlines)
                message = (detail?.isEmpty == false)
                    ? "HTTP \\(http.statusCode): \\(detail!)"
                    : "Máy chủ xác thực đang lỗi (HTTP \\(http.statusCode))."
                return
            }

            let result = try JSONDecoder().decode(KeyResponse.self, from: data)
            authenticated = result.ok
            message = result.message ?? (result.ok ? "Xác thực thành công." : "KEY không hợp lệ hoặc đã hết hạn.")
            if result.ok {
                await loadManifest()
            }
        } catch is DecodingError {
            authenticated = false
            message = "Dữ liệu xác thực không đúng định dạng."
        } catch {
            authenticated = false
            message = "Không thể kết nối máy chủ. Kiểm tra mạng và thử lại."
        }
    }

    func loadManifest() async {
        loadingCatalog = true
        defer { loadingCatalog = false }

        do {
            var request = URLRequest(url: manifestURL)
            request.timeoutInterval = 20
            request.setValue("application/json", forHTTPHeaderField: "Accept")
            let (data, response) = try await URLSession.shared.data(for: request)

            guard let http = response as? HTTPURLResponse,
                  (200...299).contains(http.statusCode) else {
                message = "GitHub chưa thể cung cấp danh sách dữ liệu."
                return
            }

            let manifest = try JSONDecoder().decode(RepoManifest.self, from: data)
            packages = manifest.packages
            message = "Đã tải \(packages.count) mục dữ liệu."
        } catch {
            message = "Không tải được danh sách từ GitHub. Vui lòng thử lại."
        }
    }
}

struct ContentView: View {
    @StateObject private var model = SASUKEModel()

    private var filteredPackages: [PatchPackage] {
        model.packages.filter { ($0.category ?? "").uppercased() == model.selectedCategory }
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.20, green: 0.02, blue: 0.34), Color(red: 0.035, green: 0.015, blue: 0.07), .black],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 20) {
                    header
                    if model.authenticated {
                        catalog
                    } else {
                        loginPanel
                    }
                }
                .padding(18)
                .frame(maxWidth: 620)
                .frame(maxWidth: .infinity)
            }
        }
        .tint(Color.purple)
    }

    private var header: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(Color.purple.opacity(0.22))
                    .frame(width: 86, height: 86)
                Image(systemName: "eye.fill")
                    .font(.system(size: 42, weight: .bold))
                    .foregroundStyle(Color.purple.opacity(0.95))
                    .shadow(color: .purple, radius: 14)
            }
            Text("SASUKE")
                .font(.system(size: 32, weight: .black, design: .rounded))
                .tracking(4)
            Text("PURPLE AURA")
                .font(.caption.weight(.bold))
                .tracking(3)
                .foregroundStyle(.purple.opacity(0.9))
        }
        .padding(.top, 22)
        .frame(maxWidth: .infinity)
    }

    private var loginPanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("XÁC THỰC KEY")
                .font(.headline)

            SecureField("Nhập KEY của bạn", text: $model.key)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(14)
                .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 13))

            Button {
                Task { await model.verifyKey() }
            } label: {
                HStack {
                    if model.loading { ProgressView().tint(.white) }
                    Text(model.loading ? "ĐANG KIỂM TRA..." : "XÁC THỰC")
                }
                .fontWeight(.bold)
                .frame(maxWidth: .infinity)
                .padding(14)
                .background(
                    LinearGradient(colors: [.purple, Color(red: 0.48, green: 0.12, blue: 0.85)], startPoint: .leading, endPoint: .trailing),
                    in: RoundedRectangle(cornerRadius: 13)
                )
            }
            .disabled(model.loading)

            if !model.message.isEmpty {
                Text(model.message)
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.8))
            }
        }
        .padding(18)
        .background(.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(.purple.opacity(0.5), lineWidth: 1))
        .padding(.top, 18)
    }

    private var catalog: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("KHO DỮ LIỆU")
                    .font(.headline)
                Spacer()
                Button {
                    Task { await model.loadManifest() }
                } label: {
                    HStack(spacing: 5) {
                        if model.loadingCatalog { ProgressView().controlSize(.small) }
                        Text("Tải lại")
                    }
                    .font(.caption.weight(.semibold))
                }
                .disabled(model.loadingCatalog)
            }

            HStack(spacing: 10) {
                categoryButton("AIM", title: "CHỨC NĂNG", symbol: "eye.fill")
                categoryButton("ANTIBAN", title: "ANTIBAN", symbol: "shield.lefthalf.filled")
            }

            if filteredPackages.isEmpty {
                Text("Chưa có mục dữ liệu trong danh mục này.")
                    .foregroundStyle(.white.opacity(0.65))
                    .padding(.vertical, 12)
            } else {
                ForEach(filteredPackages) { item in
                    packageCard(item)
                }
            }

            if !model.message.isEmpty {
                Text(model.message)
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.6))
            }

            Text("Ứng dụng chỉ xác thực KEY và hiển thị thông tin từ GitHub. Không sửa đổi trò chơi hoặc tự động hóa gameplay.")
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.55))
                .padding(.top, 6)
        }
        .padding(16)
        .background(.black.opacity(0.3), in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(.purple.opacity(0.4), lineWidth: 1))
        .padding(.top, 12)
    }

    private func packageCard(_ item: PatchPackage) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 10) {
                Image(systemName: item.symbolName)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.purple)
                    .frame(width: 34, height: 34)
                    .background(.purple.opacity(0.15), in: RoundedRectangle(cornerRadius: 10))

                VStack(alignment: .leading, spacing: 3) {
                    Text(item.name)
                        .font(.subheadline.weight(.bold))
                    Text(item.author ?? "Tác giả chưa cập nhật")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.55))
                }

                Spacer()

                Text(item.version ?? "—")
                    .font(.caption.monospaced().weight(.semibold))
                    .foregroundStyle(.purple.opacity(0.95))
            }

            if let summary = item.summary, !summary.isEmpty {
                Text(summary)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.7))
            }

            if let compatibility = item.osCompatibility {
                Label(compatibility, systemImage: "iphone")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.55))
            }

            Text("Thông tin tham khảo • Chưa có thao tác áp dụng")
                .font(.caption2)
                .foregroundStyle(.orange.opacity(0.9))
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 15))
        .overlay(RoundedRectangle(cornerRadius: 15).stroke(.purple.opacity(0.28), lineWidth: 1))
    }

    private func categoryButton(_ category: String, title: String, symbol: String) -> some View {
        Button {
            model.selectedCategory = category
        } label: {
            Label(title, systemImage: symbol)
                .font(.caption.weight(.bold))
                .frame(maxWidth: .infinity)
                .padding(12)
                .background(
                    model.selectedCategory == category ? Color.purple.opacity(0.7) : .white.opacity(0.07),
                    in: RoundedRectangle(cornerRadius: 12)
                )
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(.purple.opacity(0.5), lineWidth: 1))
        }
    }
}

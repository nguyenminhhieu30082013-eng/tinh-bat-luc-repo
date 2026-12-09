import SwiftUI

private let keyAPI = URL(string: "https://tinhbatluc-key.hk5ypn8wvy-437.workers.dev/api/verify")!
private let manifestURL = URL(string: "https://raw.githubusercontent.com/nguyenminhhieu30082013-eng/tinh-bat-luc-repo/main/repo.json")!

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
    var id: String { identifier }
}

struct KeyResponse: Decodable {
    let ok: Bool
}

@MainActor
final class SASUKEModel: ObservableObject {
    @Published var key = ""
    @Published var authenticated = false
    @Published var loading = false
    @Published var message = ""
    @Published var packages: [PatchPackage] = []
    @Published var selectedCategory = "AIM"

    func verifyKey() async {
        guard !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            message = "Vui lòng nhập KEY."
            return
        }
        loading = true
        defer { loading = false }
        do {
            var request = URLRequest(url: keyAPI)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: ["key": key])
            let (data, _) = try await URLSession.shared.data(for: request)
            let result = try JSONDecoder().decode(KeyResponse.self, from: data)
            authenticated = result.ok
            message = result.ok ? "Xác thực thành công." : "KEY không hợp lệ hoặc đã hết hạn."
            if result.ok { await loadManifest() }
        } catch {
            message = "Không thể xác thực. Kiểm tra kết nối và thử lại."
        }
    }

    func loadManifest() async {
        do {
            let (data, _) = try await URLSession.shared.data(from: manifestURL)
            let manifest = try JSONDecoder().decode(RepoManifest.self, from: data)
            packages = manifest.packages
        } catch {
            message = "Không tải được danh sách dữ liệu GitHub."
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
            LinearGradient(colors: [Color(red: 0.20, green: 0.02, blue: 0.34), Color(red: 0.035, green: 0.015, blue: 0.07), .black], startPoint: .top, endPoint: .bottom)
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
                Circle().fill(Color.purple.opacity(0.22)).frame(width: 86, height: 86)
                Image(systemName: "eye.fill")
                    .font(.system(size: 42, weight: .bold))
                    .foregroundStyle(Color.purple.opacity(0.95))
                    .shadow(color: .purple, radius: 14)
            }
            Text("SASUKE").font(.system(size: 32, weight: .black, design: .rounded)).tracking(4)
            Text("PURPLE AURA").font(.caption.weight(.bold)).tracking(3).foregroundStyle(.purple.opacity(0.9))
        }
        .padding(.top, 22)
        .frame(maxWidth: .infinity)
    }

    private var loginPanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("XÁC THỰC KEY").font(.headline)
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
                    Text("XÁC THỰC")
                }
                .fontWeight(.bold)
                .frame(maxWidth: .infinity)
                .padding(14)
                .background(LinearGradient(colors: [.purple, Color(red: 0.48, green: 0.12, blue: 0.85)], startPoint: .leading, endPoint: .trailing), in: RoundedRectangle(cornerRadius: 13))
            }
            .disabled(model.loading)
            if !model.message.isEmpty {
                Text(model.message).font(.footnote).foregroundStyle(.white.opacity(0.8))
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
                Text("KHO DỮ LIỆU").font(.headline)
                Spacer()
                Button("Tải lại") { Task { await model.loadManifest() } }
                    .font(.caption.weight(.semibold))
            }
            HStack(spacing: 10) {
                categoryButton("AIM", title: "CHỨC NĂNG")
                categoryButton("ANTIBAN", title: "ANTIBAN")
            }
            if filteredPackages.isEmpty {
                Text("Chưa có mục dữ liệu trong danh mục này.")
                    .foregroundStyle(.white.opacity(0.65))
                    .padding(.vertical, 12)
            } else {
                ForEach(filteredPackages) { item in
                    VStack(alignment: .leading, spacing: 7) {
                        HStack {
                            Image(systemName: "eye.fill").foregroundStyle(.purple)
                            Text(item.name).font(.subheadline.weight(.bold))
                            Spacer()
                            Text(item.version ?? "—").font(.caption.monospaced()).foregroundStyle(.purple.opacity(0.9))
                        }
                        if let summary = item.summary {
                            Text(summary).font(.caption).foregroundStyle(.white.opacity(0.65))
                        }
                        Text("Thông tin tham khảo • Chưa có thao tác áp dụng")
                            .font(.caption2).foregroundStyle(.orange.opacity(0.9))
                    }
                    .padding(14)
                    .background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 15))
                    .overlay(RoundedRectangle(cornerRadius: 15).stroke(.purple.opacity(0.28), lineWidth: 1))
                }
            }
            Text("Ứng dụng hiện chỉ xác thực KEY và hiển thị dữ liệu từ GitHub. Không sửa đổi hoặc tác động vào trò chơi.")
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.55))
                .padding(.top, 6)
        }
        .padding(16)
        .background(.black.opacity(0.3), in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(.purple.opacity(0.4), lineWidth: 1))
        .padding(.top, 12)
    }

    private func categoryButton(_ category: String, title: String) -> some View {
        Button {
            model.selectedCategory = category
        } label: {
            Text(title)
                .font(.caption.weight(.bold))
                .frame(maxWidth: .infinity)
                .padding(12)
                .background(model.selectedCategory == category ? Color.purple.opacity(0.7) : .white.opacity(0.07), in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(.purple.opacity(0.5), lineWidth: 1))
        }
    }
}

import SwiftUI
import WebKit
import Security

private let keyWebsiteURL = URL(string: "https://tinhbatluc-key.hk5ypn8wvy-437.workers.dev/")!
private let keyWebsiteHost = "tinhbatluc-key.hk5ypn8wvy-437.workers.dev"
private let keyVerifyURL = URL(string: "https://tinhbatluc-key.hk5ypn8wvy-437.workers.dev/api/verify")!

private enum SASUKEKeychain {
    private static let service = "com.sasuke.key-auth"
    private static let account = "verified-key"

    @discardableResult
    static func save(_ key: String) -> Bool {
        guard !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
        let data = Data(key.utf8)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        let update: [String: Any] = [kSecValueData as String: data]
        let status = SecItemUpdate(query as CFDictionary, update as CFDictionary)
        if status == errSecSuccess { return true }
        var item = query
        item[kSecValueData as String] = data
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        return SecItemAdd(item as CFDictionary, nil) == errSecSuccess
    }

    static func load() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data,
              let key = String(data: data, encoding: .utf8),
              !key.isEmpty else { return nil }
        return key
    }

    static func delete() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
    }
}

struct ContentView: View {
    @State private var isAuthenticated = false
    @State private var isCheckingSavedKey = true
    @State private var authPageID = UUID()

    var body: some View {
        Group {
            if isCheckingSavedKey {
                ZStack {
                    Color.black.ignoresSafeArea()
                    ProgressView("Đang kiểm tra KEY...")
                        .tint(.purple)
                        .foregroundStyle(.white)
                }
            } else if isAuthenticated {
                SASUKEHomeView(onLogout: {
                    SASUKEKeychain.delete()
                    withAnimation(.easeInOut(duration: 0.35)) {
                        isAuthenticated = false
                        authPageID = UUID()
                    }
                })
                .transition(.opacity.combined(with: .move(edge: .trailing)))
            } else {
                KeyWebsiteView { verifiedKey in
                    guard SASUKEKeychain.save(verifiedKey) else { return }
                    withAnimation(.spring(response: 0.55, dampingFraction: 0.86)) {
                        isAuthenticated = true
                    }
                }
                .id(authPageID)
                .ignoresSafeArea(edges: .bottom)
                .transition(.opacity)
            }
        }
        .task {
            await restoreSavedKey()
        }
        .preferredColorScheme(.dark)
    }

    @MainActor
    private func restoreSavedKey() async {
        guard let savedKey = SASUKEKeychain.load() else {
            isCheckingSavedKey = false
            return
        }

        do {
            var request = URLRequest(url: keyVerifyURL)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.timeoutInterval = 20
            request.httpBody = try JSONSerialization.data(withJSONObject: ["key": savedKey])

            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse,
                  (200...299).contains(http.statusCode),
                  let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let ok = json["ok"] as? Bool,
                  ok else {
                SASUKEKeychain.delete()
                isCheckingSavedKey = false
                return
            }

            isAuthenticated = true
            isCheckingSavedKey = false
        } catch {
            // Không mở khóa khi không thể xác minh với máy chủ.
            // Giữ KEY đã lưu để người dùng có thể thử lại sau.
            isCheckingSavedKey = false
        }
    }
}

private struct KeyWebsiteView: UIViewRepresentable {
    let onAuthenticationSuccess: (String) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onAuthenticationSuccess: onAuthenticationSuccess)
    }

    func makeUIView(context: Context) -> WKWebView {
        let contentController = WKUserContentController()
        let successScript = """
        (function() {
            if (window.__sasukeKeyBridge) return;
            window.__sasukeKeyBridge = true;
            var sent = false;
            var pendingKey = "";

            function remember(value) {
                if (!value) return;
                try {
                    var body = typeof value === "string" ? JSON.parse(value) : value;
                    if (body && typeof body.key === "string" && body.key.trim()) {
                        pendingKey = body.key.trim();
                    }
                } catch (_) {}
            }

            document.addEventListener("input", function(event) {
                var el = event.target;
                if (el && el.value && el.matches("input,textarea")) {
                    if (el.type === "password" || /key|code|license|serial/i.test((el.name || "") + " " + (el.id || "") + " " + (el.placeholder || ""))) {
                        pendingKey = el.value.trim();
                    }
                }
            }, true);

            function notifySuccess() {
                if (sent || !pendingKey) return;
                sent = true;
                window.webkit.messageHandlers.sasukeKeySuccess.postMessage({
                    status: "success",
                    key: pendingKey
                });
            }

            var originalFetch = window.fetch;
            if (originalFetch) {
                window.fetch = function(input, init) {
                    var url = typeof input === "string" ? input : (input && input.url) || "";
                    var body = init && init.body;
                    if (url.indexOf("/api/verify") !== -1 && body) remember(body);
                    return originalFetch.apply(this, arguments).then(function(response) {
                        if (url.indexOf("/api/verify") !== -1) {
                            response.clone().json().then(function(json) {
                                if (json && (json.ok === true || json.success === true || json.valid === true)) notifySuccess();
                            }).catch(function() {});
                        }
                        return response;
                    });
                };
            }

            var originalOpen = XMLHttpRequest.prototype.open;
            var originalSend = XMLHttpRequest.prototype.send;
            XMLHttpRequest.prototype.open = function(method, url) {
                this.__sasukeVerifyRequest = String(url).indexOf("/api/verify") !== -1;
                return originalOpen.apply(this, arguments);
            };
            XMLHttpRequest.prototype.send = function(body) {
                if (this.__sasukeVerifyRequest && body) remember(body);
                if (this.__sasukeVerifyRequest) {
                    this.addEventListener("load", function() {
                        try {
                            var json = JSON.parse(this.responseText);
                            if (json && (json.ok === true || json.success === true || json.valid === true)) notifySuccess();
                        } catch (_) {}
                    });
                }
                return originalSend.apply(this, arguments);
            };

            var observer = new MutationObserver(function() {
                if (!pendingKey || sent || !document.body) return;
                var text = document.body.innerText || "";
                if (/xác thực thành công|key hợp lệ|đã kích hoạt|verification successful|successfully verified/i.test(text)) notifySuccess();
            });
            if (document.documentElement) observer.observe(document.documentElement, { childList: true, subtree: true, characterData: true });
        })();
        """
        contentController.addUserScript(
            WKUserScript(source: successScript, injectionTime: .atDocumentEnd, forMainFrameOnly: true)
        )
        contentController.add(context.coordinator, name: "sasukeKeySuccess")

        let configuration = WKWebViewConfiguration()
        configuration.userContentController = contentController

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.allowsBackForwardNavigationGestures = true
        webView.load(URLRequest(url: keyWebsiteURL, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 30))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKScriptMessageHandler {
        private let onAuthenticationSuccess: (String) -> Void

        init(onAuthenticationSuccess: @escaping (String) -> Void) {
            self.onAuthenticationSuccess = onAuthenticationSuccess
        }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.name == "sasukeKeySuccess",
                  message.frameInfo.isMainFrame,
                  message.frameInfo.securityOrigin.host == keyWebsiteHost,
                  let payload = message.body as? [String: Any],
                  payload["status"] as? String == "success",
                  let key = payload["key"] as? String,
                  !key.isEmpty else { return }

            DispatchQueue.main.async {
                self.onAuthenticationSuccess(key)
            }
        }
    }
}

private enum SASUKETab: String, CaseIterable {
    case home = "Trang chủ"
    case account = "Tài khoản"
    case settings = "Cài đặt"
    case help = "Trợ giúp"

    var icon: String {
        switch self {
        case .home: return "house.fill"
        case .account: return "person.crop.circle.fill"
        case .settings: return "gearshape.fill"
        case .help: return "questionmark.circle.fill"
        }
    }
}

private struct PurpleWisps: View {
    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { ctx, size in
                let t = timeline.date.timeIntervalSinceReferenceDate
                for i in 0..<9 {
                    let phase = t * 0.42 + Double(i) * 0.82
                    let y = size.height * (0.18 + CGFloat(i) * 0.085)
                    let drift = CGFloat(sin(phase) * 48)
                    var path = Path()
                    path.move(to: CGPoint(x: -45, y: y + drift))
                    path.addCurve(to: CGPoint(x: size.width + 45, y: y - drift),
                                  control1: CGPoint(x: size.width * 0.28, y: y - 90 + drift),
                                  control2: CGPoint(x: size.width * 0.72, y: y + 90 - drift))
                    ctx.drawLayer { layer in
                        layer.addFilter(.blur(radius: 18))
                        layer.stroke(path, with: .color(Color.purple.opacity(0.30)),
                                     style: StrokeStyle(lineWidth: 22, lineCap: .round))
                    }
                    ctx.stroke(path, with: .color(Color.purple.opacity(0.18)),
                               style: StrokeStyle(lineWidth: 3, lineCap: .round))
                }
            }
        }
        .allowsHitTesting(false)
    }
}

private struct SasukeLogo: View {
    @State private var shine = false
    var body: some View {
        Text("SASUKE")
            .font(.custom("Georgia-BoldItalic", size: 38))
            .foregroundStyle(.white)
            .shadow(color: .purple, radius: 12)
            .overlay {
                GeometryReader { geo in
                    Rectangle()
                        .fill(LinearGradient(colors: [.clear, .white, .purple.opacity(0.9), .clear],
                                             startPoint: .leading, endPoint: .trailing))
                        .frame(width: 62)
                        .offset(x: shine ? geo.size.width + 62 : -62)
                        .mask { Text("SASUKE").font(.custom("Georgia-BoldItalic", size: 38)) }
                }
                .clipped()
            }
            .onAppear {
                withAnimation(.linear(duration: 2.8).repeatForever(autoreverses: false)) { shine = true }
            }
    }
}

private struct SASUKEHomeView: View {
    let onLogout: () -> Void
    @State private var selectedTab: SASUKETab = .home
    @State private var glow = false
    private let purple = Color(red: 0.66, green: 0.33, blue: 0.97)

    var body: some View {
        ZStack {
            GeometryReader { proxy in
                Image("48783C7D-53C6-49AC-A6F1-B814412D0A7E")
                    .resizable().scaledToFill()
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .clipped()
            }
            .ignoresSafeArea()

            LinearGradient(colors: [.black.opacity(0.40), Color(red: 0.07, green: 0.01, blue: 0.15).opacity(0.66), .black.opacity(0.88)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            PurpleWisps().ignoresSafeArea()

            Circle()
                .fill(purple.opacity(glow ? 0.22 : 0.08))
                .frame(width: 280, height: 280)
                .blur(radius: 85)
                .offset(x: 135, y: -300)
                .allowsHitTesting(false)

            VStack(spacing: 0) {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 22) {
                        header
                        switch selectedTab {
                        case .home: homeContent
                        case .account: accountContent
                        case .settings: settingsContent
                        case .help: helpContent
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 14)
                    .padding(.bottom, 22)
                }
                bottomBar
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) { glow = true }
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    Image(systemName: "eye.fill")
                        .font(.system(size: 25, weight: .bold))
                        .foregroundStyle(Color.pink)
                        .shadow(color: .pink, radius: 8)
                    SasukeLogo()
                }
                Text("A D M I N")
                    .font(.system(size: 11, weight: .heavy)).tracking(4)
                    .foregroundStyle(.white.opacity(0.78))
                Text("𝑻𝒊𝒏𝒉𝑩𝒂𝒕𝑳𝒖𝒄 🪽")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color(red: 0.91, green: 0.84, blue: 1))
                    .shadow(color: .purple, radius: 5)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Rectangle().fill(purple.opacity(0.45)).frame(width: 1, height: 82)

            VStack(spacing: 7) {
                Text("✦ KEY TIME")
                    .font(.system(size: 11, weight: .heavy)).tracking(1.5)
                    .foregroundStyle(purple)
                Text("--:--:--")
                    .font(.system(size: 20, weight: .heavy, design: .rounded).monospacedDigit())
                    .foregroundStyle(.white)
                Image(systemName: "crown.fill")
                    .foregroundStyle(Color.pink)
                    .shadow(color: .pink, radius: 7)
            }
            .frame(width: 112)
        }
        .padding(17)
        .background(.ultraThinMaterial)
        .background(Color.purple.opacity(0.14))
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(purple.opacity(glow ? 0.85 : 0.32), lineWidth: 1.4)
                .shadow(color: purple.opacity(glow ? 0.55 : 0.18), radius: glow ? 16 : 5)
        }
    }

    private var homeContent: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 9) {
                Text("CHÀO MỪNG TRỞ LẠI")
                    .font(.system(size: 12, weight: .heavy)).tracking(3)
                    .foregroundStyle(Color(red: 0.85, green: 0.71, blue: 1))
                Text("Sẵn sàng khám phá?")
                    .font(.system(size: 31, weight: .bold, design: .serif)).italic()
                    .foregroundStyle(LinearGradient(colors: [.white, Color(red: 0.78, green: 0.66, blue: 1)],
                                                    startPoint: .top, endPoint: .bottom))
                    .shadow(color: purple.opacity(0.75), radius: 8)
                Text("Quản lý và tùy chỉnh trải nghiệm ứng dụng SASUKE.")
                    .font(.system(size: 15))
                    .foregroundStyle(.white.opacity(0.76))
            }
            statusCard
            sectionTitle("TRUNG TÂM ỨNG DỤNG")
            menuCard(icon: "person.crop.circle.fill", title: "Tài khoản", subtitle: "Thông tin và trạng thái phiên") { selectedTab = .account }
            menuCard(icon: "slider.horizontal.3", title: "Cài đặt", subtitle: "Tùy chỉnh ứng dụng") { selectedTab = .settings }
            menuCard(icon: "questionmark.circle.fill", title: "Trợ giúp", subtitle: "Hướng dẫn và hỗ trợ") { selectedTab = .help }
            Text("SASUKE • iOS")
                .font(.system(size: 10, weight: .bold)).tracking(5)
                .foregroundStyle(.white.opacity(0.48))
                .frame(maxWidth: .infinity).padding(.top, 3)
        }
    }

    private var statusCard: some View {
        HStack(spacing: 13) {
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 25)).foregroundStyle(.green)
                .frame(width: 48, height: 48)
                .background(.green.opacity(0.12), in: Circle())
            VStack(alignment: .leading, spacing: 4) {
                Text("XÁC THỰC THÀNH CÔNG")
                    .font(.system(size: 13, weight: .heavy)).foregroundStyle(.white)
                Text("Phiên truy cập đã được mở")
                    .font(.system(size: 12)).foregroundStyle(.white.opacity(0.65))
            }
            Spacer()
            Circle().fill(.green).frame(width: 9, height: 9)
                .shadow(color: .green, radius: 8)
        }
        .padding(15)
        .panelStyle(purple: purple)
    }

    private var accountContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionTitle("TÀI KHOẢN")
            HStack(spacing: 13) {
                Image(systemName: "person.fill").font(.largeTitle)
                    .foregroundStyle(.white).frame(width: 54, height: 54)
                    .background(purple.opacity(0.25), in: Circle())
                VStack(alignment: .leading, spacing: 5) {
                    Text("𝑻𝒊𝒏𝒉𝑩𝒂𝒕𝑳𝒖𝒄").font(.headline).foregroundStyle(.white)
                    Text("Trạng thái: Đã xác thực").font(.caption).foregroundStyle(.green)
                }
                Spacer()
            }
            .padding(16).panelStyle(purple: purple)
            infoRow("Ứng dụng", value: "SASUKE")
            infoRow("Trạng thái KEY", value: "Đã xác thực")
            infoRow("Phiên hiện tại", value: "Đang hoạt động")
            Button(action: onLogout) {
                Label("Đăng xuất", systemImage: "rectangle.portrait.and.arrow.right")
                    .font(.headline).foregroundStyle(.white)
                    .frame(maxWidth: .infinity).padding(15)
                    .background(Color.red.opacity(0.22), in: RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)
        }
    }

    private var settingsContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionTitle("CÀI ĐẶT")
            HStack(spacing: 12) {
                Image(systemName: "shield.lefthalf.filled").font(.title2).foregroundStyle(purple)
                VStack(alignment: .leading, spacing: 4) {
                    Text("ADMIN").font(.system(size: 14, weight: .heavy)).tracking(2).foregroundStyle(.white)
                    Text("Quản trị viên SASUKE").font(.caption).foregroundStyle(.white.opacity(0.6))
                }
                Spacer()
            }
            .padding(16).panelStyle(purple: purple)
            VStack(alignment: .leading, spacing: 8) {
                Label("THỜI GIAN KEY", systemImage: "key.fill")
                    .font(.system(size: 12, weight: .heavy)).foregroundStyle(purple)
                Text("--:--:--").font(.system(size: 25, weight: .bold).monospacedDigit()).foregroundStyle(.white)
                Text("Đồng hồ sẽ hiển thị khi máy chủ xác thực cung cấp thời hạn KEY.")
                    .font(.caption).foregroundStyle(.white.opacity(0.58))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(17).panelStyle(purple: purple)
            Link(destination: URL(string: "https://zalo.me/84362627341")!) {
                Label("Liên hệ hỗ trợ qua Zalo", systemImage: "message.fill")
                    .font(.headline).foregroundStyle(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(17).panelStyle(purple: purple)
            }
        }
    }

    private var helpContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionTitle("TRỢ GIÚP")
            helpCard("Xác thực KEY", "Hoàn tất xác thực trên trang KEY để mở khóa ứng dụng.", icon: "key.fill")
            helpCard("Ghi nhớ KEY", "SASUKE sẽ tự kiểm tra KEY đã lưu khi bạn mở lại ứng dụng.", icon: "checkmark.shield.fill")
            helpCard("Hỗ trợ", "Nếu trang KEY không tải được, hãy kiểm tra kết nối mạng rồi thử lại.", icon: "lifepreserver.fill")
        }
    }

    private var bottomBar: some View {
        HStack(spacing: 0) {
            ForEach(SASUKETab.allCases, id: \.self) { tab in
                let active = selectedTab == tab
                Button {
                    withAnimation(.spring(response: 0.38, dampingFraction: 0.8)) { selectedTab = tab }
                } label: {
                    VStack(spacing: 5) {
                        Image(systemName: tab.icon).font(.system(size: 18, weight: .semibold))
                        Text(tab.rawValue).font(.system(size: 10, weight: .semibold))
                    }
                    .foregroundStyle(active ? Color.pink : .white.opacity(0.62))
                    .frame(maxWidth: .infinity).padding(.vertical, 11)
                    .background {
                        if active {
                            RoundedRectangle(cornerRadius: 17, style: .continuous)
                                .fill(purple.opacity(0.22))
                                .overlay(RoundedRectangle(cornerRadius: 17).stroke(purple.opacity(0.5)))
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(7)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 25, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 25).stroke(purple.opacity(0.48), lineWidth: 1))
        .padding(.horizontal, 10).padding(.bottom, 5)
    }

    private func sectionTitle(_ title: String) -> some View {
        HStack(spacing: 9) {
            Rectangle().fill(purple.opacity(0.85)).frame(height: 1)
            Text("◆ " + title + " ◆")
                .font(.system(size: 11, weight: .heavy)).tracking(2)
                .foregroundStyle(purple).fixedSize()
            Rectangle().fill(purple.opacity(0.85)).frame(height: 1)
        }
        .padding(.vertical, 4)
    }

    private func menuCard(icon: String, title: String, subtitle: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 13) {
                Image(systemName: icon).font(.system(size: 23))
                    .foregroundStyle(.white).frame(width: 48, height: 48)
                    .background(purple.opacity(0.25), in: Circle())
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.system(size: 17, weight: .semibold)).foregroundStyle(.white)
                    Text(subtitle).font(.system(size: 12)).foregroundStyle(.white.opacity(0.65))
                }
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color.pink)
            }
            .padding(.horizontal, 15).frame(height: 72)
            .panelStyle(purple: purple)
        }
        .buttonStyle(.plain)
    }

    private func infoRow(_ title: String, value: String) -> some View {
        HStack {
            Text(title).foregroundStyle(.white.opacity(0.62))
            Spacer()
            Text(value).fontWeight(.semibold).foregroundStyle(.white)
        }
        .font(.subheadline).padding(15).panelStyle(purple: purple)
    }

    private func helpCard(_ title: String, _ detail: String, icon: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon).font(.title3).foregroundStyle(purple).frame(width: 30)
            VStack(alignment: .leading, spacing: 5) {
                Text(title).font(.headline).foregroundStyle(.white)
                Text(detail).font(.subheadline).foregroundStyle(.white.opacity(0.65))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(16).panelStyle(purple: purple)
    }
}

private extension View {
    func panelStyle(purple: Color) -> some View {
        background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .background(purple.opacity(0.10), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(purple.opacity(0.42), lineWidth: 1))
            .shadow(color: purple.opacity(0.20), radius: 10)
    }
}

import SwiftUI
import WebKit

private let keyWebsiteURL = URL(string: "https://tinhbatluc-key.hk5ypn8wvy-437.workers.dev/")!
private let keyWebsiteHost = "tinhbatluc-key.hk5ypn8wvy-437.workers.dev"

struct ContentView: View {
    @State private var isAuthenticated = false
    @State private var authPageID = UUID()

    var body: some View {
        Group {
            if isAuthenticated {
                SASUKEHomeView(onLogout: {
                    withAnimation(.easeInOut(duration: 0.35)) {
                        isAuthenticated = false
                        authPageID = UUID()
                    }
                })
                .transition(.opacity.combined(with: .move(edge: .trailing)))
            } else {
                KeyWebsiteView {
                    withAnimation(.spring(response: 0.55, dampingFraction: 0.86)) {
                        isAuthenticated = true
                    }
                }
                .id(authPageID)
                .ignoresSafeArea(edges: .bottom)
                .transition(.opacity)
            }
        }
        .preferredColorScheme(.dark)
    }
}

private struct KeyWebsiteView: UIViewRepresentable {
    let onAuthenticationSuccess: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onAuthenticationSuccess: onAuthenticationSuccess)
    }

    func makeUIView(context: Context) -> WKWebView {
        let contentController = WKUserContentController()
        let successScript = """
        (function() {
            if (window.__sasukeKeyObserverInstalled) return;
            window.__sasukeKeyObserverInstalled = true;
            var alreadySent = false;

            function checkKeySuccess() {
                if (alreadySent || !document.body) return;
                var pageText = document.body.innerText || "";
                if (/xác thực thành công/i.test(pageText)) {
                    alreadySent = true;
                    window.webkit.messageHandlers.sasukeKeySuccess.postMessage("success");
                }
            }

            var observer = new MutationObserver(checkKeySuccess);
            function beginObserving() {
                if (!document.body) return;
                observer.observe(document.body, { childList: true, subtree: true, characterData: true });
                checkKeySuccess();
            }

            if (document.readyState === "loading") {
                document.addEventListener("DOMContentLoaded", beginObserving, { once: true });
            } else {
                beginObserving();
            }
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
        private let onAuthenticationSuccess: () -> Void

        init(onAuthenticationSuccess: @escaping () -> Void) {
            self.onAuthenticationSuccess = onAuthenticationSuccess
        }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.name == "sasukeKeySuccess",
                  message.frameInfo.isMainFrame,
                  message.frameInfo.securityOrigin.host == keyWebsiteHost,
                  let value = message.body as? String,
                  value == "success" else { return }

            DispatchQueue.main.async {
                self.onAuthenticationSuccess()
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

private struct SmokeEffect: View {
    var body: some View {
        GeometryReader { geometry in
            TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: false)) { timeline in
                let time = timeline.date.timeIntervalSinceReferenceDate
                ZStack {
                    ForEach(0..<8, id: \.self) { index in
                        let seed = Double(index)
                        let phase = time * (0.20 + seed * 0.012) + seed * 1.73
                        let width = geometry.size.width * (0.30 + CGFloat(index % 3) * 0.12)
                        let height = geometry.size.height * (0.48 + CGFloat(index % 2) * 0.22)
                        Ellipse()
                            .fill(
                                RadialGradient(
                                    colors: [
                                        Color.white.opacity(0.22),
                                        Color(red: 0.86, green: 0.82, blue: 0.94).opacity(0.13),
                                        Color(red: 0.70, green: 0.61, blue: 0.84).opacity(0.035),
                                        .clear
                                    ],
                                    center: .center,
                                    startRadius: 1,
                                    endRadius: width * 0.56
                                )
                            )
                            .frame(width: width, height: height)
                            .blur(radius: 15 + CGFloat(index % 3) * 5)
                            .rotationEffect(.degrees(sin(phase * 0.7) * 24 + seed * 17))
                            .offset(
                                x: CGFloat(sin(phase)) * geometry.size.width * 0.25
                                    + (CGFloat(index) - 3.5) * geometry.size.width * 0.035,
                                y: CGFloat(cos(phase * 0.72)) * geometry.size.height * 0.22
                                    + CGFloat(index % 3 - 1) * geometry.size.height * 0.10
                            )
                            .opacity(0.48 + 0.28 * (0.5 + 0.5 * sin(phase * 0.8)))
                    }

                    ForEach(0..<4, id: \.self) { index in
                        let phase = time * 0.16 + Double(index) * 2.1
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [.clear, Color.white.opacity(0.20), Color(red: 0.82, green: 0.75, blue: 0.94).opacity(0.12), .clear],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: geometry.size.width * 0.82, height: 5 + CGFloat(index % 2) * 4)
                            .blur(radius: 8)
                            .rotationEffect(.degrees(sin(phase) * 13 - 8))
                            .offset(
                                x: CGFloat(sin(phase * 0.8)) * geometry.size.width * 0.16,
                                y: CGFloat(index - 2) * geometry.size.height * 0.22
                                    + CGFloat(cos(phase)) * geometry.size.height * 0.08
                            )
                            .opacity(0.42)
                    }
                }
                .frame(width: geometry.size.width, height: geometry.size.height)
                .clipped()
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct SASUKEHomeView: View {
    let onLogout: () -> Void
    @State private var selectedTab: SASUKETab = .home
    @State private var glow = false
    @State private var notificationsEnabled = true
    @State private var hapticsEnabled = true

    private let purple = Color(red: 0.62, green: 0.34, blue: 0.98)

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.035, green: 0.025, blue: 0.075), Color(red: 0.08, green: 0.035, blue: 0.15), Color.black],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            Circle()
                .fill(purple.opacity(glow ? 0.22 : 0.09))
                .frame(width: 260, height: 260)
                .blur(radius: 70)
                .offset(x: 130, y: -300)
                .allowsHitTesting(false)

            VStack(spacing: 0) {
                header

                ScrollView(showsIndicators: false) {
                    Group {
                        switch selectedTab {
                        case .home: homeContent
                        case .account: accountContent
                        case .settings: settingsContent
                        case .help: helpContent
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 18)
                    .padding(.bottom, 24)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
                }

                bottomBar
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) {
                glow = true
            }
        }
    }

    private var header: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 5) {
                Text("𝑺𝑨𝑺𝑼𝑲𝑬")
                    .font(.system(size: 25, weight: .black, design: .serif))
                    .italic()
                    .tracking(0.6)
                    .foregroundStyle(.white)
                    .shadow(color: .white.opacity(0.42), radius: glow ? 10 : 4)

                Text("ADMIN")
                    .font(.system(size: 9, weight: .heavy))
                    .tracking(2.2)
                    .foregroundStyle(Color.white.opacity(0.62))

                Text("𝑻𝒊𝒏𝒉𝑩𝒂𝒕𝑳𝒖𝒄🪽")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Rectangle()
                .fill(Color.white.opacity(0.22))
                .frame(width: 1, height: 62)

            VStack(spacing: 7) {
                Text("✦ KEY TIME")
                    .font(.system(size: 10, weight: .heavy))
                    .tracking(1.5)
                    .foregroundStyle(Color(red: 0.86, green: 0.77, blue: 0.94))

                Text("-- : -- : --")
                    .font(.system(size: 19, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.75)
                    .lineLimit(1)

                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color(red: 0.78, green: 0.68, blue: 0.91))
                    .accessibilityLabel("KEY đã xác thực")
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 17)
        .padding(.vertical, 15)
        .background {
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.16, green: 0.10, blue: 0.23),
                        Color(red: 0.105, green: 0.065, blue: 0.16),
                        Color(red: 0.19, green: 0.12, blue: 0.25)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                SmokeEffect()
                    .opacity(0.9)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [.white.opacity(0.48), purple.opacity(0.75), .white.opacity(0.16)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        }
        .shadow(color: purple.opacity(glow ? 0.24 : 0.12), radius: glow ? 20 : 11, y: 5)
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 8)
    }

    private var homeContent: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 8) {
                Text("CHÀO MỪNG TRỞ LẠI")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(2.4)
                    .foregroundStyle(purple)
                Text("Sẵn sàng khám phá?")
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text("Quản lý và tùy chỉnh trải nghiệm ứng dụng SASUKE.")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.62))
            }
            .padding(.top, 8)

            HStack(spacing: 12) {
                Image(systemName: "lock.shield.fill")
                    .font(.title2)
                    .foregroundStyle(.green)
                VStack(alignment: .leading, spacing: 3) {
                    Text("XÁC THỰC THÀNH CÔNG")
                        .font(.system(size: 11, weight: .heavy))
                        .tracking(1)
                        .foregroundStyle(.white)
                    Text("Phiên truy cập đã được mở")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.58))
                }
                Spacer()
                Circle().fill(.green).frame(width: 7, height: 7)
            }
            .padding(16)
            .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(.white.opacity(0.08), lineWidth: 1))

            sectionLabel("TRUNG TÂM ỨNG DỤNG")

            VStack(spacing: 11) {
                dashboardCard(icon: "person.crop.circle", title: "Tài khoản", subtitle: "Thông tin và trạng thái phiên", tab: .account)
                dashboardCard(icon: "slider.horizontal.3", title: "Cài đặt", subtitle: "Tùy chỉnh giao diện ứng dụng", tab: .settings)
                dashboardCard(icon: "questionmark.circle", title: "Trợ giúp", subtitle: "Hướng dẫn sử dụng và hỗ trợ", tab: .help)
            }

            Text("SASUKE  •  iOS")
                .font(.system(size: 9, weight: .semibold))
                .tracking(2)
                .foregroundStyle(.white.opacity(0.3))
                .frame(maxWidth: .infinity)
                .padding(.top, 8)
        }
    }

    private var accountContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionLabel("TÀI KHOẢN")
            HStack(spacing: 14) {
                Image(systemName: "person.fill")
                    .font(.largeTitle)
                    .foregroundStyle(.white)
                    .frame(width: 58, height: 58)
                    .background(purple.opacity(0.22), in: Circle())
                VStack(alignment: .leading, spacing: 5) {
                    Text("Người dùng SASUKE")
                        .font(.headline)
                        .foregroundStyle(.white)
                    Text("Trạng thái: Đã xác thực")
                        .font(.caption)
                        .foregroundStyle(.green)
                }
                Spacer()
            }
            .padding(18)
            .panelStyle()
            infoRow("Ứng dụng", value: "SASUKE")
            infoRow("Trạng thái KEY", value: "Đã xác thực")
            infoRow("Phiên hiện tại", value: "Đang hoạt động")
            Button(action: onLogout) {
                Label("Đăng xuất", systemImage: "rectangle.portrait.and.arrow.right")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(15)
                    .background(Color.red.opacity(0.2), in: RoundedRectangle(cornerRadius: 14))
            }
            .padding(.top, 8)
        }
    }

    private var settingsContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionLabel("CÀI ĐẶT ỨNG DỤNG")
            Toggle(isOn: $notificationsEnabled) {
                settingLabel("Thông báo", detail: "Cho phép hiển thị thông báo trong ứng dụng")
            }
            .tint(purple)
            .padding(16)
            .panelStyle()

            Toggle(isOn: $hapticsEnabled) {
                settingLabel("Phản hồi rung", detail: "Rung nhẹ khi thao tác")
            }
            .tint(purple)
            .padding(16)
            .panelStyle()

            HStack {
                Text("Giao diện")
                    .foregroundStyle(.white)
                Spacer()
                Text("Tím đen")
                    .foregroundStyle(purple)
                    .font(.subheadline.weight(.semibold))
            }
            .padding(16)
            .panelStyle()
        }
    }

    private var helpContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionLabel("TRỢ GIÚP")
            helpCard("Xác thực KEY", "Mở SASUKE và hoàn tất xác thực trên trang KEY. Chỉ phiên được xác nhận mới vào được trang chủ.", icon: "key.fill")
            helpCard("Điều hướng", "Dùng thanh điều hướng phía dưới để mở Trang chủ, Tài khoản, Cài đặt và Trợ giúp.", icon: "hand.tap.fill")
            helpCard("Hỗ trợ", "Nếu trang KEY không tải được, hãy kiểm tra kết nối mạng rồi mở lại ứng dụng.", icon: "lifepreserver.fill")
        }
    }

    private var bottomBar: some View {
        HStack(spacing: 0) {
            ForEach(SASUKETab.allCases, id: \.self) { tab in
                Button {
                    withAnimation(.spring(response: 0.36, dampingFraction: 0.82)) {
                        selectedTab = tab
                    }
                } label: {
                    VStack(spacing: 5) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 17, weight: .semibold))
                        Text(tab.rawValue)
                            .font(.system(size: 9, weight: .semibold))
                    }
                    .foregroundStyle(selectedTab == tab ? purple : .white.opacity(0.45))
                    .frame(maxWidth: .infinity)
                    .padding(.top, 12)
                    .padding(.bottom, 8)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .background(.ultraThinMaterial)
        .overlay(alignment: .top) {
            Rectangle().fill(.white.opacity(0.08)).frame(height: 1)
        }
    }

    private func sectionLabel(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 10, weight: .heavy))
            .tracking(2)
            .foregroundStyle(purple)
            .padding(.top, 4)
    }

    private func dashboardCard(icon: String, title: String, subtitle: String, tab: SASUKETab) -> some View {
        Button {
            withAnimation(.spring(response: 0.36, dampingFraction: 0.82)) {
                selectedTab = tab
            }
        } label: {
            HStack(spacing: 13) {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(purple.opacity(0.2), in: RoundedRectangle(cornerRadius: 13))
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.headline).foregroundStyle(.white)
                    Text(subtitle).font(.caption).foregroundStyle(.white.opacity(0.55))
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(purple)
            }
            .padding(14)
            .background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 17))
            .overlay(RoundedRectangle(cornerRadius: 17).stroke(.white.opacity(0.07), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func infoRow(_ title: String, value: String) -> some View {
        HStack {
            Text(title).foregroundStyle(.white.opacity(0.62))
            Spacer()
            Text(value).foregroundStyle(.white).fontWeight(.semibold)
        }
        .font(.subheadline)
        .padding(15)
        .panelStyle()
    }

    private func settingLabel(_ title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).foregroundStyle(.white).font(.subheadline.weight(.semibold))
            Text(detail).foregroundStyle(.white.opacity(0.55)).font(.caption)
        }
    }

    private func helpCard(_ title: String, _ detail: String, icon: String) -> some View {
        HStack(alignment: .top, spacing: 13) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(purple)
                .frame(width: 36)
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.headline).foregroundStyle(.white)
                Text(detail).font(.subheadline).foregroundStyle(.white.opacity(0.62))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .panelStyle()
    }
}

private extension View {
    func panelStyle() -> some View {
        self
            .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(.white.opacity(0.07), lineWidth: 1))
    }
}

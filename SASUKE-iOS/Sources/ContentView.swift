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
    case home = "Chức năng"
    case settings = "Cài đặt"

    var icon: String {
        switch self {
        case .home: return "eye.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

private struct SmokeEffect: View {

    var body: some View {
        TimelineView(
            .animation(minimumInterval: 1.0 / 30.0)
        ) { timeline in

            let time = timeline.date.timeIntervalSinceReferenceDate

            Canvas { context, size in

                for i in 0..<18 {

                    let index = Double(i)
                    let phase = time * 0.55 + index * 1.7

                    let x = size.width * (
                        0.08 + CGFloat((i % 6)) * 0.17
                    ) + CGFloat(sin(phase) * 38)

                    let y = size.height * (
                        0.15 + CGFloat(i % 9) * 0.105
                    ) - CGFloat((phase.truncatingRemainder(
                        dividingBy: 5
                    ))) * 13

                    let radius = CGFloat(35 + (i % 4) * 15)

                    let rect = CGRect(
                        x: x - radius,
                        y: y - radius,
                        width: radius * 2,
                        height: radius * 2
                    )

                    context.drawLayer { layer in

                        layer.addFilter(.blur(radius: 24))

                        layer.fill(
                            Path(ellipseIn: rect),
                            with: .radialGradient(
                                Gradient(colors: [
                                    Color.purple.opacity(0.38),
                                    Color(red: 0.5, green: 0.0, blue: 1)
                                        .opacity(0.20),
                                    Color.purple.opacity(0)
                                ]),
                                center: CGPoint(x: x, y: y),
                                startRadius: 2,
                                endRadius: radius
                            )
                        )
                    }
                }

                // PURPLE LIGHT PARTICLES
                for i in 0..<35 {

                    let phase = time * 0.7 + Double(i) * 2.1

                    let x = CGFloat(
                        (sin(phase * 0.8) + 1) / 2
                    ) * size.width

                    let y = CGFloat(
                        (cos(phase) + 1) / 2
                    ) * size.height

                    let rect = CGRect(
                        x: x,
                        y: y,
                        width: 3,
                        height: 3
                    )

                    context.fill(
                        Path(ellipseIn: rect),
                        with: .color(.purple.opacity(0.9))
                    )
                }
            }
        }
        .drawingGroup()
        .allowsHitTesting(false)
    }
}


private struct SasukeLogo: View {
    @State private var animate = false

    var body: some View {
        Text("SASUKE")
            .font(.custom("Georgia-BoldItalic", size: 38))
            .foregroundColor(.white)
            .shadow(color: .purple, radius: 12)
            .overlay {
                GeometryReader { geo in
                    Rectangle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    .clear,
                                    .white.opacity(0.9),
                                    .purple.opacity(0.8),
                                    .clear
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: 65)
                        .offset(x: animate ? geo.size.width + 65 : -65)
                        .mask {
                            Text("SASUKE")
                                .font(.custom("Georgia-BoldItalic", size: 38))
                        }
                }
                .clipped()
            }
            .onAppear {
                withAnimation(
                    .linear(duration: 2.5)
                    .repeatForever(autoreverses: false)
                ) {
                    animate = true
                }
            }
    }
}

private struct SASUKEHomeView: View {
    let onLogout: () -> Void
    @State private var selectedTab: SASUKETab = .home
    @State private var glow = false

    private let purple = Color(red: 0.62, green: 0.34, blue: 0.98)

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.025, green: 0.008, blue: 0.065),
                    Color(red: 0.10, green: 0.015, blue: 0.22),
                    Color.black
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            SmokeEffect()
                .ignoresSafeArea()
                .allowsHitTesting(false)

            Circle()
                .fill(purple.opacity(glow ? 0.20 : 0.08))
                .frame(width: 280, height: 280)
                .blur(radius: 85)
                .offset(x: 135, y: -300)
                .allowsHitTesting(false)

            VStack(spacing: 0) {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 28) {
                        header

                        if selectedTab == .home {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("CHÀO MỪNG TRỞ LẠI")
                                    .font(.system(size: 13, weight: .heavy))
                                    .tracking(4)
                                    .foregroundStyle(purple)

                                Text("Sẵn sàng khám phá?")
                                    .font(.system(size: 30, weight: .heavy))
                                    .foregroundStyle(.white)

                                Text("Quản lý và tùy chỉnh trải nghiệm ứng dụng SASUKE.")
                                    .font(.system(size: 16))
                                    .foregroundStyle(.white.opacity(0.70))
                            }

                            statusCard

                            Text("S A S U K E   •   I O S")
                                .font(.system(size: 12, weight: .bold))
                                .tracking(5)
                                .foregroundStyle(.white.opacity(0.5))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 18)
                        } else {
                            settingsContent
                        }
                    }
                    .padding(.horizontal, 22)
                    .padding(.top, 18)
                    .padding(.bottom, 20)
                }

                bottomBar
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                glow = true
            }
        }
    }

    private var header: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 7) {
                SasukeLogo()

                Text("A D M I N")
                    .font(.system(size: 12, weight: .heavy))
                    .tracking(4)
                    .foregroundStyle(.white.opacity(0.8))

                Text("TinhBatLuc 🪶")
                    .font(.custom("Georgia-BoldItalic", size: 16))
                    .foregroundStyle(.white)
            }

            Spacer()

            Rectangle()
                .fill(.white.opacity(0.25))
                .frame(width: 1, height: 85)

            VStack(spacing: 10) {
                Text("✦ KEY TIME")
                    .font(.system(size: 13, weight: .heavy))
                    .tracking(3)
                    .foregroundStyle(purple.opacity(0.95))

                Text("-- : -- : --")
                    .font(.system(size: 21, weight: .heavy).monospacedDigit())
                    .foregroundStyle(.white)

                Image(systemName: "checkmark.seal.fill")
                    .foregroundStyle(purple)
            }
        }
        .padding(20)
        .background(.ultraThinMaterial)
        .background(Color.purple.opacity(0.13))
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(Color.purple.opacity(glow ? 0.9 : 0.3), lineWidth: 1.5)
                .shadow(color: .purple.opacity(glow ? 0.7 : 0.2), radius: glow ? 18 : 5)
        }
    }

    private var statusCard: some View {
        HStack(spacing: 16) {
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 28))
                .foregroundStyle(.green)

            VStack(alignment: .leading, spacing: 5) {
                Text("XÁC THỰC THÀNH CÔNG")
                    .font(.system(size: 15, weight: .heavy))
                    .foregroundStyle(.white)

                Text("Phiên truy cập đã được mở")
                    .font(.system(size: 14))
                    .foregroundStyle(.white.opacity(0.65))
            }

            Spacer()

            Circle()
                .fill(.green)
                .frame(width: 10, height: 10)
                .shadow(color: .green, radius: 8)
        }
        .padding(18)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(.purple.opacity(0.3), lineWidth: 1)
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
            sectionLabel("CÀI ĐẶT")

            HStack(spacing: 14) {
                Image(systemName: "shield.lefthalf.filled")
                    .font(.title2)
                    .foregroundStyle(purple)
                    .frame(width: 46, height: 46)
                    .background(purple.opacity(0.18), in: RoundedRectangle(cornerRadius: 14))
                VStack(alignment: .leading, spacing: 5) {
                    Text("ADMIN")
                        .font(.system(size: 15, weight: .heavy))
                        .tracking(2)
                        .foregroundStyle(.white)
                    Text("Quản trị viên SASUKE")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.58))
                }
                Spacer()
            }
            .padding(17)
            .panelStyle()

            VStack(alignment: .leading, spacing: 10) {
                Label("THỜI GIAN KEY", systemImage: "key.fill")
                    .font(.system(size: 12, weight: .heavy))
                    .tracking(1.5)
                    .foregroundStyle(purple)
                Text("-- : -- : --")
                    .font(.system(size: 25, weight: .bold).monospacedDigit())
                    .foregroundStyle(.white)
                Text("Thời gian KEY sẽ hiển thị khi ứng dụng nhận được dữ liệu hạn dùng từ máy chủ xác thực.")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.55))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .panelStyle()

            Link(destination: URL(string: "https://zalo.me/84362627341")!) {
                HStack(spacing: 14) {
                    Image(systemName: "message.fill")
                        .font(.title2)
                        .foregroundStyle(.white)
                        .frame(width: 46, height: 46)
                        .background(Color.blue.opacity(0.65), in: RoundedRectangle(cornerRadius: 14))
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Zalo Mờ TịnhVN")
                            .font(.system(size: 15, weight: .heavy))
                            .foregroundStyle(.white)
                        Text("zalo.me/84362627341")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.62))
                    }
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .foregroundStyle(purple)
                }
                .padding(17)
                .panelStyle()
            }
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

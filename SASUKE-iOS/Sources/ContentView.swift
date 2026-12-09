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
                    isAuthenticated = false
                    authPageID = UUID()
                })
            } else {
                KeyWebsiteView {
                    isAuthenticated = true
                }
                .id(authPageID)
                .ignoresSafeArea(edges: .bottom)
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

            function checkKeySuccess() {
                var pageText = document.body ? (document.body.innerText || "") : "";
                if (pageText.toLocaleLowerCase().includes("xác thực thành công")) {
                    window.webkit.messageHandlers.sasukeKeySuccess.postMessage("success");
                }
            }

            var observer = new MutationObserver(checkKeySuccess);
            function beginObserving() {
                if (document.body) {
                    observer.observe(document.body, {
                        childList: true,
                        subtree: true,
                        characterData: true
                    });
                    checkKeySuccess();
                }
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
        webView.load(URLRequest(
            url: keyWebsiteURL,
            cachePolicy: .reloadIgnoringLocalCacheData,
            timeoutInterval: 30
        ))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKScriptMessageHandler {
        private let onAuthenticationSuccess: () -> Void

        init(onAuthenticationSuccess: @escaping () -> Void) {
            self.onAuthenticationSuccess = onAuthenticationSuccess
        }

        func userContentController(
            _ userContentController: WKUserContentController,
            didReceive message: WKScriptMessage
        ) {
            guard message.name == "sasukeKeySuccess",
                  message.frameInfo.isMainFrame,
                  message.frameInfo.securityOrigin.host == keyWebsiteHost,
                  let value = message.body as? String,
                  value == "success" else {
                return
            }

            DispatchQueue.main.async {
                self.onAuthenticationSuccess()
            }
        }
    }
}

private struct SASUKEHomeView: View {
    let onLogout: () -> Void

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.035, green: 0.045, blue: 0.075)
                    .ignoresSafeArea()

                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("SASUKE")
                            .font(.system(size: 32, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                        Text("Bạn đã xác thực KEY thành công")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.65))
                    }

                    HStack(spacing: 12) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.title2)
                            .foregroundStyle(.green)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("KEY hợp lệ")
                                .font(.headline)
                                .foregroundStyle(.white)
                            Text("Quyền truy cập đã được xác nhận")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.6))
                        }
                        Spacer()
                    }
                    .padding()
                    .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 16))

                    Text("TRUNG TÂM ỨNG DỤNG")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white.opacity(0.55))

                    VStack(spacing: 12) {
                        HomeRow(icon: "person.crop.circle", title: "Tài khoản", detail: "Thông tin phiên sử dụng")
                        HomeRow(icon: "slider.horizontal.3", title: "Cài đặt", detail: "Thiết lập ứng dụng")
                        HomeRow(icon: "questionmark.circle", title: "Trợ giúp", detail: "Hướng dẫn và hỗ trợ")
                    }

                    Spacer()

                    Button(action: onLogout) {
                        Text("Đăng xuất")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
                    }
                }
                .padding(20)
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}

private struct HomeRow: View {
    let icon: String
    let title: String
    let detail: String

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.white)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.6))
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption.weight(.bold))
                .foregroundStyle(.white.opacity(0.4))
        }
        .padding(14)
        .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16))
    }
}

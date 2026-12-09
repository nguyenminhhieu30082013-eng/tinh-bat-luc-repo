import SwiftUI
import WebKit

private let keyWebsiteURL = URL(string: "https://tinhbatluc-key.hk5ypn8wvy-437.workers.dev/")!

struct ContentView: View {
    var body: some View {
        KeyWebsiteView()
            .ignoresSafeArea(edges: .bottom)
            .preferredColorScheme(.dark)
    }
}

private struct KeyWebsiteView: UIViewRepresentable {
    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.allowsBackForwardNavigationGestures = true
        webView.load(URLRequest(url: keyWebsiteURL, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 30))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        // Keep the embedded authentication page loaded while SwiftUI updates.
    }
}

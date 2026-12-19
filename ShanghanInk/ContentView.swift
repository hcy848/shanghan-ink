import SwiftUI
import WebKit

struct ContentView: View {
    var body: some View {
        InkWebView()
            .ignoresSafeArea()
    }
}

struct InkWebView: UIViewRepresentable {
    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()   // 持久化 localStorage（学习进度）
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.uiDelegate = context.coordinator
        webView.navigationDelegate = context.coordinator
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.scrollView.bounces = true
        webView.backgroundColor = UIColor(red: 0.90, green: 0.87, blue: 0.82, alpha: 1.0)

        let url = prepareHTML()
        webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}

    /// 将内置 HTML 复制到 Documents（仅首次），保证 localStorage  origin 稳定、进度持久。
    private func prepareHTML() -> URL {
        let fm = FileManager.default
        let docs = fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dest = docs.appendingPathComponent("shanghan.html")
        if !fm.fileExists(atPath: dest.path),
           let src = Bundle.main.url(forResource: "index", withExtension: "html") {
            try? fm.copyItem(at: src, to: dest)
        }
        return fm.fileExists(atPath: dest.path)
            ? dest
            : (Bundle.main.url(forResource: "index", withExtension: "html") ?? dest)
    }

    final class Coordinator: NSObject, WKUIDelegate, WKNavigationDelegate {
        /// target="_blank" 的外部文献链接交给系统浏览器，不打断答题。
        func webView(_ webView: WKWebView,
                     createWebViewWithConfiguration configuration: WKWebViewConfiguration,
                     for navigationAction: WKNavigationAction,
                     windowFeatures: WKWindowFeatures) -> WKWebView? {
            if let url = navigationAction.request.url { openExternally(url) }
            return nil
        }

        /// 拦截由页面触发的 http(s) 导航（文献链接），用系统浏览器打开。
        func webView(_ webView: WKWebView,
                     decidePolicyFor navigationAction: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            if navigationAction.navigationType == .linkActivated,
               let url = navigationAction.request.url,
               let scheme = url.scheme?.lowercased(),
               scheme == "http" || scheme == "https" {
                openExternally(url)
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }

        private func openExternally(_ url: URL) {
            guard var comps = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return }
            // 统一 https 走系统浏览器
            guard let scheme = comps.scheme?.lowercased(), scheme == "http" || scheme == "https" else { return }
            if comps.scheme == "http" { comps.scheme = "https" }
            guard let finalURL = comps.url else { return }
            UIApplication.shared.open(finalURL, options: [:], completionHandler: nil)
        }
    }
}

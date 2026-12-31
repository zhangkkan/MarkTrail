import SwiftUI
import WebKit
import UniformTypeIdentifiers

final class Images: NSObject, WKURLSchemeHandler {
    func webView(_ webView: WKWebView, stop urlSchemeTask: WKURLSchemeTask) {}
    func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
        guard let url = task.request.url, url.host == "local",
              let type = UTType(filenameExtension: url.pathExtension), type.conforms(to: .image),
              let mime = type.preferredMIMEType,
              let data = try? Data(contentsOf: URL(fileURLWithPath: url.path), options: .mappedIfSafe)
        else { task.didFailWithError(URLError(.fileDoesNotExist)); return }
        task.didReceive(URLResponse(url: url, mimeType: mime, expectedContentLength: data.count, textEncodingName: nil))
        task.didReceive(data)
        task.didFinish()
    }
}

@MainActor final class Reader: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
    let web: WKWebView
    var ready = false
    var revision = 0
    var pending: [() -> Void] = []
    var open: ((URL) -> Void)?
    override init() {
        let config = WKWebViewConfiguration()
        config.setURLSchemeHandler(Images(), forURLScheme: "mtimage")
        web = WKWebView(frame: .zero, configuration: config)
        super.init()
        web.navigationDelegate = self
        config.userContentController.add(self, name: "link")
        let page = Bundle.main.resourceURL!.appendingPathComponent("Web/index.html")
        web.loadFileURL(page, allowingReadAccessTo: page.deletingLastPathComponent())
    }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        ready = true
        webView.unregisterDraggedTypes()
        pending.forEach { $0() }
        pending.removeAll()
    }
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let href = message.body as? String, let url = URL(string: href) else { return }
        if ["http","https","mailto"].contains(url.scheme?.lowercased() ?? "") { NSWorkspace.shared.open(url) }
        else if url.scheme == nil, url.host == nil, url.markdown { open?(url) }
    }
    func show(_ source: String, url: URL, keep: Bool, completion: @escaping (Result<Any, Error>) -> Void) {
        revision += 1
        let id = revision
        var base = URLComponents(url: url, resolvingAgainstBaseURL: true)!
        base.scheme = "mtimage"
        base.host = "local"
        let draw = { [self] in
            guard revision == id else {
                web.callAsyncJavaScript("return heading(md.parse(source, {}))", arguments: ["source":source], in:nil, in:.page) { completion($0) }
                return
            }
            web.callAsyncJavaScript("return render(source, base, keep)",
                arguments: ["source":source,"base":base.string!,"keep":keep], in: nil, in: .page) { result in
                completion(result)
            }
        }
        if ready { draw() } else { pending.append(draw) }
    }
}

struct Preview: NSViewRepresentable {
    let reader: Reader
    func makeNSView(context: Context) -> WKWebView { reader.web }
    func updateNSView(_ nsView: WKWebView, context: Context) {}
}

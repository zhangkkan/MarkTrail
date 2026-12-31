import SwiftUI
import WebKit
import UniformTypeIdentifiers

struct OutlineItem: Identifiable, Equatable {
    let id: String
    let level: Int
    let text: String
}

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
    var revealLocal: ((URL) -> Void)?
    var onCopy: ((String) -> Void)?
    var onOutline: (([OutlineItem]) -> Void)?

    override init() {
        let config = WKWebViewConfiguration()
        config.setURLSchemeHandler(Images(), forURLScheme: "mtimage")
        web = WKWebView(frame: .zero, configuration: config)
        super.init()
        web.navigationDelegate = self
        config.userContentController.add(self, name: "link")
        config.userContentController.add(self, name: "copy")
        config.userContentController.add(self, name: "outline")
        let page = Bundle.main.resourceURL!.appendingPathComponent("Web/index.html")
        web.loadFileURL(page, allowingReadAccessTo: page.deletingLastPathComponent())
    }

    func detach() {
        web.configuration.userContentController.removeScriptMessageHandler(forName: "link")
        web.configuration.userContentController.removeScriptMessageHandler(forName: "copy")
        web.configuration.userContentController.removeScriptMessageHandler(forName: "outline")
        web.navigationDelegate = nil
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        ready = true
        webView.unregisterDraggedTypes()
        pending.forEach { $0() }
        pending.removeAll()
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        switch message.name {
        case "copy":
            if let text = message.body as? String { onCopy?(text) }
        case "outline":
            if let raw = message.body as? [[String: Any]] {
                let items = raw.compactMap { dict -> OutlineItem? in
                    guard let id = dict["id"] as? String,
                          let text = dict["text"] as? String,
                          let levelNum = dict["level"] as? NSNumber else { return nil }
                    return OutlineItem(id: id, level: levelNum.intValue, text: text)
                }
                onOutline?(items)
            }
        default:
            guard let href = message.body as? String, let url = URL(string: href) else { return }
            if ["http", "https", "mailto"].contains(url.scheme?.lowercased() ?? "") {
                NSWorkspace.shared.open(url)
            } else if url.scheme == nil, url.host == nil {
                if url.markdown { open?(url) }
                else { revealLocal?(url) }
            }
        }
    }

    func show(_ source: String, url: URL, keep: Bool, restoreY: Double = 0, completion: @escaping (Result<Any, Error>) -> Void) {
        revision += 1
        let id = revision
        var base = URLComponents(url: url, resolvingAgainstBaseURL: true)!
        base.scheme = "mtimage"
        base.host = "local"
        let draw = { [self] in
            guard revision == id else {
                web.callAsyncJavaScript("return heading(md.parse(source, {}))", arguments: ["source": source], in: nil, in: .page) { completion($0) }
                return
            }
            web.callAsyncJavaScript(
                "return render(source, base, keep, restoreY)",
                arguments: ["source": source, "base": base.string!, "keep": keep, "restoreY": restoreY],
                in: nil, in: .page
            ) { result in
                completion(result)
            }
        }
        if ready { draw() } else { pending.append(draw) }
    }

    func find(_ query: String, step: Int, completion: @escaping (Int, Int) -> Void) {
        guard ready else { completion(0, 0); return }
        web.callAsyncJavaScript("return mtFind(query, step)", arguments: ["query": query, "step": step], in: nil, in: .page) { result in
            if case .success(let value) = result, let dict = value as? [String: Any],
               let total = dict["total"] as? NSNumber, let current = dict["current"] as? NSNumber {
                completion(current.intValue, total.intValue)
            } else {
                completion(0, 0)
            }
        }
    }

    func clearFind() {
        guard ready else { return }
        web.evaluateJavaScript("mtClearFind()")
    }

    func scrollTo(heading id: String) {
        guard ready else { return }
        web.callAsyncJavaScript("mtScrollTo(id)", arguments: ["id": id], in: nil, in: .page)
    }

    func captureScrollY(_ completion: @escaping (Double) -> Void) {
        guard ready else { completion(0); return }
        web.evaluateJavaScript("mtScrollY()") { value, _ in
            completion((value as? NSNumber)?.doubleValue ?? 0)
        }
    }

    func setZoom(_ zoom: Double) {
        web.pageZoom = zoom
    }
}

struct Preview: NSViewRepresentable {
    let reader: Reader
    func makeNSView(context: Context) -> WKWebView { reader.web }
    func updateNSView(_ nsView: WKWebView, context: Context) {}
}

import SwiftUI
import WebKit

// Separate web content keeps the reader's layout, scroll position and scripts intact.
@MainActor final class SourceEditor: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
    let web: WKWebView
    weak var model: Model?
    var ready = false
    var reloading = false

    init(_ model: Model) {
        let config = WKWebViewConfiguration()
        config.setURLSchemeHandler(Images(), forURLScheme:"mtimage")
        web = WKWebView(frame:.zero, configuration:config)
        web.pageZoom = model.zoom
        self.model = model
        super.init()
        web.navigationDelegate = self
        web.configuration.userContentController.add(self, name: "draft")
        web.configuration.userContentController.add(self, name: "codeCopy")
        let page = Bundle.main.resourceURL!.appendingPathComponent("Web/editor.html")
        web.loadFileURL(page, allowingReadAccessTo: page.deletingLastPathComponent())
    }
    func detach() {
        web.configuration.userContentController.removeScriptMessageHandler(forName: "draft")
        web.configuration.userContentController.removeScriptMessageHandler(forName: "codeCopy")
        web.navigationDelegate = nil
        model = nil
    }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        guard let model, let url = model.current else { return }
        let live = model.liveEditing
        var base = URLComponents(url:url,resolvingAgainstBaseURL:true)!
        base.scheme = "mtimage"
        base.host = "local"
        webView.unregisterDraggedTypes()
        webView.callAsyncJavaScript("editor.start(source,live,base); return true", arguments:["source":model.source,"live":live,"base":base.string!], in:nil, in:.page) { [weak self] result in
            guard let self, let model = self.model else { return }
            switch result {
            case .success:
                self.ready = true
                if live != model.liveEditing { self.switchMode(model.liveEditing) }
                self.web.window?.makeFirstResponder(self.web)
            case .failure(let error):
                model.notice = error.localizedDescription
                model.stopEditing()
            }
        }
    }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        ready = false
        model?.notice = "编辑器已停止。请先保存或另存当前草稿，再重新进入源码模式。"
    }
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let text = message.body as? String else { return }
        if message.name == "codeCopy" {
            if model?.liveEditing == true { model?.copy(text) }
        } else { model?.updateDraft(text) }
    }
    func switchMode(_ live: Bool) {
        guard ready else { return }
        web.window?.makeFirstResponder(web)
        web.callAsyncJavaScript("editor.switchMode(live); return true", arguments:["live":live], in:nil, in:.page) { [weak self] result in
            if case .failure(let error) = result, let model = self?.model, model.liveEditing == live {
                model.liveEditing.toggle()
                model.notice = error.localizedDescription
            }
        }
    }
    func command(_ redo: Bool) {
        web.evaluateJavaScript(redo ? "editor.redo()" : "editor.undo()")
    }
    func find(_ query: String, step: Int, completion: @escaping (Int, Int) -> Void) {
        guard ready else { completion(0, 0); return }
        web.callAsyncJavaScript("return editor.find(query, step)", arguments: ["query": query, "step": step], in: nil, in: .page) { result in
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
        web.evaluateJavaScript("editor.clearFind()")
    }
    func jumpToHeading(_ text: String) {
        guard ready else { return }
        web.callAsyncJavaScript("editor.jumpToHeading(text)", arguments: ["text": text], in: nil, in: .page)
    }
    func reload(_ text: String, stamp: Stamp) {
        guard let model, ready, !reloading else { return }
        reloading = true
        web.callAsyncJavaScript("return editor.reload(source,original)",
            arguments:["source":text,"original":model.source], in:nil, in:.page) { [weak self] result in
            guard let self, let model = self.model else { return }
            self.reloading = false
            guard (try? result.get() as? Bool) == true else {
                if model.dirty { model.conflict = true }
                return
            }
            model.accept(text, stamp:stamp)
        }
    }
}

struct SourcePane: NSViewRepresentable {
    let editor: SourceEditor
    func makeNSView(context: Context) -> WKWebView { editor.web }
    func updateNSView(_ nsView: WKWebView, context: Context) {}
}

enum DocumentWrite {
    enum Failure: Error { case changed }
    static func replace(_ url: URL, original: String, draft: String) throws -> Stamp {
        let target = url.resolvingSymlinksInPath()
        var coordinationError: NSError?
        var result: Result<Stamp,Error>?
        NSFileCoordinator().coordinate(writingItemAt: target, options:.forReplacing, error:&coordinationError) { path in
            result = Result {
                guard let disk = try? Data(contentsOf:path), disk.elementsEqual(original.utf8)
                else { throw Failure.changed }
                guard FileManager.default.isWritableFile(atPath:path.path) else {
                    throw CocoaError(.fileWriteNoPermission)
                }
                try Data(draft.utf8).write(to:path, options:.atomic)
                return try Stamp(path)
            }
        }
        if let coordinationError { throw coordinationError }
        guard let result else { throw Failure.changed }
        return try result.get()
    }
}

extension Model {
    func beginEditing(live: Bool = false) {
        guard stamp != nil, problem == nil, !loading else { return }
        liveEditing = live
        if let editor {
            editor.switchMode(live)
            return
        }
        draft = source
        editor = SourceEditor(self)
    }
    func updateDraft(_ text: String) {
        draft = text
        let changed = !source.utf8.elementsEqual(text.utf8)
        if dirty != changed { dirty = changed }
    }
    func accept(_ text: String, stamp: Stamp) {
        self.stamp = stamp
        source = text
        draft = text
        dirty = false
        conflict = false
        if let url = current {
            missing.remove(url.path)
            render(text, url:url, keep:true, id:generation)
        }
    }
    func diskChanged(_ url: URL) {
        guard let editor else { open(url,refresh:true); return }
        guard !conflict, !editor.reloading, editor.ready else { return }
        guard let info = try? Stamp(url), let data = try? Data(contentsOf:url),
              let text = DocumentBytes.decode(data) else {
            conflict = true
            scan()
            return
        }
        if data.elementsEqual(source.utf8) { stamp = info }
        else if dirty { conflict = true }
        else { editor.reload(text,stamp:info) }
    }
    @discardableResult func saveDocument() -> Bool {
        guard let url = current, let editor, !editor.reloading else { return false }
        if conflict { return saveCopy() }
        guard dirty else { return true }
        do {
            let info = try DocumentWrite.replace(url, original:source, draft:draft)
            accept(draft,stamp:info)
            return true
        } catch DocumentWrite.Failure.changed {
            conflict = true
            scan()
        } catch {
            notice = "保存失败，草稿已保留。\n" + error.localizedDescription
        }
        return false
    }
    @discardableResult func saveCopy() -> Bool {
        guard let url = current, editor != nil else { return false }
        let panel = NSSavePanel()
        panel.title = "将草稿另存为新文件"
        panel.nameFieldStringValue = url.deletingPathExtension().lastPathComponent + " - 副本.md"
        panel.directoryURL = url.deletingLastPathComponent()
        guard panel.runModal() == .OK, let destination = panel.url else { return false }
        guard destination.markdown else { notice = "请使用 .md 或 .markdown 扩展名"; return false }
        do {
            try Data(draft.utf8).write(to:destination,options:.withoutOverwriting)
            stopEditing()
            open(destination)
            return true
        } catch {
            notice = "另存失败，请选用新的文件名。\n" + error.localizedDescription
            return false
        }
    }
    func stopEditing() {
        editor?.detach()
        editor = nil
        liveEditing = false
        draft = ""
        dirty = false
        conflict = false
    }
    @discardableResult func finishEditing() -> Bool {
        guard editor != nil else { return true }
        if dirty {
            let alert = NSAlert()
            alert.messageText = "要保存对「\(current?.lastPathComponent ?? "")」的修改吗？"
            alert.informativeText = conflict ? "原文件已变化或无法读取，请另存为新文件以保留草稿。" : "不保存将丢弃本次未保存的修改。"
            alert.addButton(withTitle:conflict ? "另存为…" : "保存")
            alert.addButton(withTitle:"取消").keyEquivalent = "\u{1b}"
            alert.addButton(withTitle:"不保存").hasDestructiveAction = true
            switch alert.runModal() {
            case .alertFirstButtonReturn: guard saveDocument() else { return false }
            case .alertThirdButtonReturn: break
            default: return false
            }
        }
        let reload = conflict
        stopEditing()
        if reload, let current { open(current,refresh:true) }
        return true
    }
}

enum DocumentBytes {
    static func decode(_ data: Data) -> String? {
        // Foundation's UTF-8 decoder strips a BOM. Retain it for exact conflict checks.
        let text = String(decoding:data,as:UTF8.self)
        return data.elementsEqual(text.utf8) ? text : nil
    }
}

extension SourceEditor {
    func insertBlock(_ type: String) {
        guard ready, model?.liveEditing == true else { return }
        web.callAsyncJavaScript("editor.addBlock(kind)",arguments:["kind":type],in:nil,in:.page) { [weak self] result in
            if case .failure(let error) = result { self?.model?.notice = error.localizedDescription }
        }
    }

    // The app reads the clipboard only in response to a native paste command.
    func pasteImage(from board: NSPasteboard) -> Bool {
        guard ready, let model, model.liveEditing, let url = model.current,
              let type = board.availableType(from:[.png,.tiff]),
              let bytes = board.data(forType:type),
              let bitmap = NSBitmapImageRep(data:bytes),
              let png = bitmap.representation(using:.png,properties:[:]) else { return false }
        let fm = FileManager.default
        let folder = url.deletingLastPathComponent().appendingPathComponent("assets",isDirectory:true)
        do {
            if !fm.fileExists(atPath:folder.path) {
                try fm.createDirectory(at:folder,withIntermediateDirectories:false)
            }
            let attrs = try fm.attributesOfItem(atPath:folder.path)
            guard attrs[.type] as? FileAttributeType == .typeDirectory else {
                model.notice = "assets 必须是文档旁的普通文件夹。"
                return true
            }
            let name = "image-" + UUID().uuidString.lowercased() + ".png"
            try png.write(to:folder.appendingPathComponent(name),options:.withoutOverwriting)
            web.callAsyncJavaScript("editor.addImage(path)",arguments:["path":"assets/"+name],in:nil,in:.page) { [weak self] result in
                if case .failure = result { self?.model?.notice = "图片已保存到 assets/\(name)，插入链接失败。" }
            }
        } catch {
            model.notice = "无法保存图片。\n" + error.localizedDescription
        }
        return true
    }
}

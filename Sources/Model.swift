import SwiftUI
import UniformTypeIdentifiers

extension URL {
    var markdown: Bool { ["md","markdown"].contains(pathExtension.lowercased()) }
}

@MainActor final class Model: ObservableObject {
    @Published var history: History
    @Published var current: URL?
    @Published var stamp: Stamp?
    @Published var missing = Set<String>()
    @Published var now = Date()
    @Published var query = ""
    @Published var sidebar = true
    @Published var problem: String?
    @Published var notice: String?
    let reader = Reader()
    @Published var liveEditing = false
    @Published var editor: SourceEditor?
    @Published var dirty = false
    @Published var conflict = false
    var draft = ""
    var source = ""
    var writable = true
    var generation = 0
    let reads = DispatchQueue(label: "MarkTrail.read", qos: .userInitiated)
    var loading = false
    var timer: Timer?
    var lastScan = Date.distantPast
    init(storage: URL? = nil) {
        let file = storage ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("MarkTrail/history.json")
        do { history = try History(file: file) }
        catch {
            history = try! History(file: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
            writable = false
            notice = "历史记录无法读取，本次仅在内存中记录。\n\(error.localizedDescription)"
        }
        reader.open = { [weak self] link in
            guard let self, let current = self.current else { return }
            self.open(URL(fileURLWithPath: link.path, relativeTo: current.deletingLastPathComponent()).absoluteURL)
        }
        timer = Timer.scheduledTimer(withTimeInterval: 0.75, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.poll() }
        }
        scan()
    }
    func save() {
        guard writable else { return }
        do { try history.save() } catch { notice = error.localizedDescription }
    }
    func scan() {
        now = Date()
        lastScan = now
        let paths = history.entries.map(\.path)
        DispatchQueue.global(qos: .utility).async {
            let gone = Set(paths.filter { path in
                do { _ = try FileManager.default.attributesOfItem(atPath: path); return false }
                catch { return [NSFileNoSuchFileError, NSFileReadNoSuchFileError].contains((error as NSError).code) }
            })
            DispatchQueue.main.async { self.missing = gone }
        }
    }
    func poll() {
        if Date().timeIntervalSince(lastScan) > 15 { scan() }
        guard let url = current, !loading, !conflict else { return }
        let previous = stamp
        let id = generation
        DispatchQueue.global(qos: .utility).async {
            let changed = (try? Stamp(url)) != previous
            DispatchQueue.main.async {
                if changed && self.generation == id && self.stamp == previous { self.diskChanged(url) }
            }
        }
    }
    func openAll(_ urls: [URL]) {
        guard finishEditing() else { return }
        for url in urls { open(url) }
    }
    func open(_ input: URL, refresh: Bool = false) {
        let url = input.standardizedFileURL
        guard url.isFileURL, url.markdown else { notice = "请选择 .md 或 .markdown 文件"; return }
        if !refresh, !finishEditing() { return }
        generation += 1
        let id = generation
        loading = true
        if !refresh { current = url; stamp = nil; problem = nil; source = ""; query = "" }
        reads.async {
            let result = Result { () throws -> (Stamp,String) in
                let info = try Stamp(url)
                let data = try Data(contentsOf:url)
                guard let text = DocumentBytes.decode(data) else { throw CocoaError(.fileReadInapplicableStringEncoding) }
                return (info,text)
            }
            DispatchQueue.main.async {
                if case .success = result, !refresh {
                    self.history.visit(url.path)
                    self.save()
                }
                if self.generation == id { self.loading = false }
                switch result {
                case .failure(let error):
                    guard self.generation == id else { return }
                    self.stamp = try? Stamp(url)
                    self.problem = error.localizedDescription
                    self.scan()
                case .success(let (info,text)):
                    if self.generation == id {
                        self.stamp = info
                        self.problem = nil
                        self.source = text
                    }
                    self.missing.remove(url.path)
                    self.render(text, url:url, keep:refresh, id:id)
                }
            }
        }
    }
    func render(_ text: String, url: URL, keep: Bool, id: Int) {
        let visible = text.hasPrefix("\u{feff}") ? String(text.dropFirst()) : text
        reader.show(visible, url: url, keep: keep) { result in
            switch result {
            case .success(let title):
                if let i = self.history.entries.firstIndex(where: { $0.path == url.path }),
                   let title = title as? String, self.history.entries[i].title != title {
                    self.history.entries[i].title = title
                    self.save()
                }
            case .failure(let error):
                if self.generation == id { self.problem = error.localizedDescription }
            }
        }
    }
    func remove(_ paths: Set<String>) {
        history.entries.removeAll { paths.contains($0.path) }
        missing.subtract(paths)
        save()
    }
    func pin(_ entry: Entry) {
        if let i = history.entries.firstIndex(where: { $0.id == entry.id }) {
            history.entries[i].pinned.toggle()
            save()
        }
    }
    func choose() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = ["md","markdown"].compactMap { UTType(filenameExtension: $0) }
        panel.allowsMultipleSelection = true
        if panel.runModal() == .OK { openAll(panel.urls) }
    }
    func copy(_ string: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(string, forType: .string)
    }
    func edit(_ url: URL) {
        launch(url, bundleID: "com.microsoft.VSCode", name: "Visual Studio Code")
    }

    func terminal(_ url: URL) {
        launch(url.deletingLastPathComponent(), bundleID: "com.apple.Terminal", name: "终端")
    }

    static let qspaceID = "com.jinghaoshe.qspace.pro"
    static let qspaceApp = NSWorkspace.shared.urlForApplication(withBundleIdentifier: qspaceID)

    func revealInQSpace(_ url: URL) {
        if let app = Self.qspaceApp, let bundle = Bundle(url: app) {
            let key = "QSpace Pro/Reveal"
            let service = bundle.localizedString(forKey: key, value: nil, table: "ServicesMenu")
            let board = NSPasteboard.withUniqueName()
            defer { board.releaseGlobally() }
            let filenames = NSPasteboard.PasteboardType("NSFilenamesPboardType")
            board.declareTypes([filenames, .fileURL], owner: nil)
            board.setPropertyList([url.path], forType: filenames)
            board.setString(url.absoluteString, forType: .fileURL)
            if NSPerformService(key, board) { return }
            if service != key && NSPerformService(service, board) { return }
        }
        launch(url.deletingLastPathComponent(), bundleID: Self.qspaceID, name: "QSpace Pro")
    }

    private func launch(_ url: URL, bundleID: String, name: String) {
        guard let app = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID)
        else { notice = "未找到\(name)"; return }
        NSWorkspace.shared.open([url], withApplicationAt: app, configuration: .init()) { _,error in
            if let error { DispatchQueue.main.async { self.notice = error.localizedDescription } }
        }
    }

    func vim(_ url: URL) {
        guard (try? url.resourceValues(forKeys: [.isRegularFileKey]))?.isRegularFile == true
        else { notice = "文件不存在或无法访问"; return }
        guard let script = VimCommand.script(for: url) else {
            notice = "路径中含有控制字符，无法传给终端。"
            return
        }
        var error: NSDictionary?
        NSAppleScript(source: script)?.executeAndReturnError(&error)
        if let error {
            let reason = error[NSAppleScript.errorMessage] as? String ?? "无法启动 Vim"
            notice = reason + "\n请检查「系统设置 → 隐私与安全性 → 自动化」中 MarkTrail 对终端的访问权限。"
        }
    }
}

enum VimCommand {
    static func script(for url: URL) -> String? {
        guard url.isFileURL, url.path.rangeOfCharacter(from: .controlCharacters) == nil,
              url.path.rangeOfCharacter(from: .newlines) == nil else { return nil }
        // Escape the AppleScript literal first. AppleScript's quoted form handles shell quoting.
        func literal(_ path: String) -> String {
            let value = path.replacingOccurrences(of: "\\", with: "\\\\")
                .replacingOccurrences(of: "\"", with: "\\\"")
            return "\"" + value + "\""
        }
        return """
        set folderPath to \(literal(url.deletingLastPathComponent().path))
        set filePath to \(literal(url.path))
        set commandText to "cd -- " & quoted form of folderPath & " && /usr/bin/vim -- " & quoted form of filePath
        tell application id "com.apple.Terminal"
            do script commandText
            activate
        end tell
        """
    }
}

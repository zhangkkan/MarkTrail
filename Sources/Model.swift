import Combine
import SwiftUI
import UniformTypeIdentifiers

extension URL {
    var markdown: Bool { ["md","markdown"].contains(pathExtension.lowercased()) }
}

@MainActor final class HistoryStore: ObservableObject {
    @Published var history: History
    @Published var missing = Set<String>()
    @Published var now = Date()
    @Published var zoom: Double {
        didSet { UserDefaults.standard.set(zoom, forKey: "MarkTrail.zoom") }
    }
    var scrollPositions: [String: Double] = [:]
    var writable = true
    var lastScan = Date.distantPast
    var initNotice: String?

    init(storage: URL? = nil) {
        let savedZoom = UserDefaults.standard.double(forKey: "MarkTrail.zoom")
        zoom = (savedZoom >= 0.75 && savedZoom <= 1.75) ? savedZoom : 1.0
        let file = storage ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("MarkTrail/history.json")
        do { history = try History(file: file) }
        catch {
            history = try! History(file: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
            writable = false
            initNotice = "历史记录无法读取，本次仅在内存中记录。\n\(error.localizedDescription)"
        }
        scan()
    }

    func save() throws {
        guard writable else { return }
        try history.save()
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

    func visit(_ path: String) throws {
        history.visit(path)
        try save()
    }

    func setTitle(_ title: String, for path: String) throws {
        if let i = history.entries.firstIndex(where: { $0.path == path }), history.entries[i].title != title {
            history.entries[i].title = title
            try save()
        }
    }

    func remove(_ paths: Set<String>) throws {
        history.entries.removeAll { paths.contains($0.path) }
        missing.subtract(paths)
        try save()
    }

    func pin(_ entry: Entry) throws {
        if let i = history.entries.firstIndex(where: { $0.id == entry.id }) {
            history.entries[i].pinned.toggle()
            try save()
        }
    }

    func adjustZoom(_ delta: Double) {
        let next = ((zoom + delta) * 100).rounded() / 100
        zoom = min(1.75, max(0.75, next))
    }

    func resetZoom() {
        zoom = 1.0
    }
}

@MainActor final class Model: ObservableObject {
    let store: HistoryStore
    private var storeSub: AnyCancellable?
    private var zoomSub: AnyCancellable?

    var history: History {
        get { store.history }
        set { store.history = newValue }
    }
    var missing: Set<String> {
        get { store.missing }
        set { store.missing = newValue }
    }
    var now: Date {
        get { store.now }
        set { store.now = newValue }
    }
    var zoom: Double { store.zoom }

    @Published var current: URL?
    @Published var stamp: Stamp?
    @Published var query = ""
    @Published var sidebar = true
    @Published var problem: String?
    @Published var notice: String?
    @Published var outline: [OutlineItem] = []
    @Published var showOutline = false
    @Published var showFind = false
    @Published var findQuery = ""
    @Published var findCurrent = 0
    @Published var findTotal = 0
    let reader = Reader()
    @Published var liveEditing = false
    @Published var editor: SourceEditor?
    @Published var dirty = false
    @Published var conflict = false
    var draft = ""
    var source = ""
    var generation = 0
    let reads = DispatchQueue(label: "MarkTrail.read", qos: .userInitiated)
    var loading = false
    var timer: Timer?
    var openInNewWindow: ((URL) -> Void)?

    convenience init(storage: URL? = nil) {
        self.init(store: HistoryStore(storage: storage))
    }

    init(store: HistoryStore) {
        self.store = store
        if let err = store.initNotice {
            notice = err
            store.initNotice = nil
        }
        storeSub = store.objectWillChange.sink { [weak self] _ in
            self?.objectWillChange.send()
        }
        zoomSub = store.$zoom.sink { [weak self] value in
            self?.reader.setZoom(value)
            self?.editor?.web.pageZoom = value
        }
        reader.setZoom(store.zoom)
        reader.open = { [weak self] link in
            guard let self, let current = self.current else { return }
            self.open(URL(fileURLWithPath: link.path, relativeTo: current.deletingLastPathComponent()).absoluteURL)
        }
        reader.revealLocal = { [weak self] link in
            guard let self, let current = self.current else { return }
            let resolved = URL(fileURLWithPath: link.path, relativeTo: current.deletingLastPathComponent()).standardizedFileURL
            if FileManager.default.fileExists(atPath: resolved.path) {
                NSWorkspace.shared.activateFileViewerSelecting([resolved])
            } else {
                self.notice = "未找到链接指向的本地文件：\n\(resolved.lastPathComponent)"
            }
        }
        reader.onCopy = { [weak self] text in
            self?.copy(text)
        }
        reader.onOutline = { [weak self] items in
            self?.outline = items
        }
        timer = Timer.scheduledTimer(withTimeInterval: 0.75, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.poll() }
        }
    }

    func cleanup() {
        timer?.invalidate()
        timer = nil
        stopEditing()
        reader.detach()
        storeSub = nil
        zoomSub = nil
    }

    func save() {
        do { try store.save() } catch { notice = error.localizedDescription }
    }

    func scan() {
        store.scan()
    }

    func poll() {
        if Date().timeIntervalSince(store.lastScan) > 15 { store.scan() }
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
        if !refresh, let prev = current, prev != url {
            let prevPath = prev.path
            reader.captureScrollY { [weak store] y in
                store?.scrollPositions[prevPath] = y
            }
        }
        generation += 1
        let id = generation
        loading = true
        if !refresh {
            current = url
            stamp = nil
            problem = nil
            source = ""
            query = ""
            outline = []
            showOutline = false
            if showFind { closeFind() }
        }
        reads.async {
            let result = Result { () throws -> (Stamp,String) in
                let info = try Stamp(url)
                let data = try Data(contentsOf:url)
                guard let text = DocumentBytes.decode(data) else { throw CocoaError(.fileReadInapplicableStringEncoding) }
                return (info,text)
            }
            DispatchQueue.main.async {
                if case .success = result, !refresh {
                    do { try self.store.visit(url.path) } catch { self.notice = error.localizedDescription }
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
                    self.store.missing.remove(url.path)
                    let restoreY = refresh ? 0 : (self.store.scrollPositions[url.path] ?? 0)
                    self.render(text, url:url, keep:refresh, restoreY:restoreY, id:id)
                }
            }
        }
    }

    func render(_ text: String, url: URL, keep: Bool, restoreY: Double = 0, id: Int) {
        let visible = text.hasPrefix("\u{feff}") ? String(text.dropFirst()) : text
        reader.show(visible, url: url, keep: keep, restoreY: restoreY) { result in
            switch result {
            case .success(let title):
                if let title = title as? String {
                    do { try self.store.setTitle(title, for: url.path) } catch { self.notice = error.localizedDescription }
                }
            case .failure(let error):
                if self.generation == id { self.problem = error.localizedDescription }
            }
        }
    }

    func openFind() {
        guard current != nil, problem == nil else { return }
        showFind = true
        if !findQuery.isEmpty { runFind(step: 0) }
    }

    func closeFind() {
        showFind = false
        findQuery = ""
        findCurrent = 0
        findTotal = 0
        reader.clearFind()
        editor?.clearFind()
    }

    func runFind(step: Int = 0) {
        let q = findQuery
        if let editor {
            editor.find(q, step: step) { [weak self] current, total in
                self?.findCurrent = current
                self?.findTotal = total
            }
        } else {
            reader.find(q, step: step) { [weak self] current, total in
                self?.findCurrent = current
                self?.findTotal = total
            }
        }
    }

    func jumpToHeading(_ item: OutlineItem) {
        showOutline = false
        if let editor {
            editor.jumpToHeading(item.text)
        } else {
            reader.scrollTo(heading: item.id)
        }
    }

    func zoomIn() { store.adjustZoom(0.1) }
    func zoomOut() { store.adjustZoom(-0.1) }
    func zoomReset() { store.resetZoom() }

    func remove(_ paths: Set<String>) {
        do { try store.remove(paths) } catch { notice = error.localizedDescription }
    }

    func pin(_ entry: Entry) {
        do { try store.pin(entry) } catch { notice = error.localizedDescription }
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

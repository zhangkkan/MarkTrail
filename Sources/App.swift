import SwiftUI

@MainActor final class WindowSession {
    let model: Model
    let window: NSWindow
    init(model: Model, window: NSWindow) {
        self.model = model
        self.window = window
    }
}

@MainActor final class Delegate: NSObject, NSApplicationDelegate, NSWindowDelegate, NSMenuItemValidation {
    let store = HistoryStore()
    var sessions: [WindowSession] = []

    var activeSession: WindowSession? {
        if let key = NSApp.keyWindow, let match = sessions.first(where: { $0.window === key }) {
            return match
        }
        return sessions.last
    }

    var activeModel: Model? { activeSession?.model }

    func applicationWillFinishLaunching(_ notification: Notification) {
        let bar = NSMenu()
        let menus: [(String, [(String, String, String, NSEvent.ModifierFlags)])] = [
            ("MarkTrail", [
                ("隐藏 MarkTrail", "hide:", "h", [.command]),
                ("退出 MarkTrail", "terminate:", "q", [.command])
            ]),
            ("文件", [
                ("新建窗口", "newWindow:", "n", [.command]),
                ("打开…", "choose:", "o", [.command]),
                ("-", "", "", []),
                ("保存", "saveFile:", "s", [.command]),
                ("另存为…", "saveCopy:", "s", [.command, .shift]),
                ("-", "", "", []),
                ("关闭窗口", "performClose:", "w", [.command])
            ]),
            ("编辑", [
                ("撤销", "undo:", "z", [.command]),
                ("重做", "redo:", "z", [.command, .shift]),
                ("-", "", "", []),
                ("剪切", "cut:", "x", [.command]),
                ("复制", "copy:", "c", [.command]),
                ("粘贴", "pasteContent:", "v", [.command]),
                ("全选", "selectAll:", "a", [.command]),
                ("-", "", "", []),
                ("查找…", "openFind:", "f", [.command]),
                ("查找下一个", "findNext:", "g", [.command]),
                ("查找上一个", "findPrevious:", "g", [.command, .shift])
            ]),
            ("视图", [
                ("阅读模式", "readMode:", "1", [.command]),
                ("实时编辑", "liveMode:", "2", [.command]),
                ("源码编辑", "sourceMode:", "3", [.command]),
                ("-", "", "", []),
                ("文档大纲", "toggleOutline:", "o", [.command, .shift]),
                ("-", "", "", []),
                ("放大", "zoomIn:", "=", [.command]),
                ("缩小", "zoomOut:", "-", [.command]),
                ("实际大小", "zoomReset:", "0", [.command])
            ]),
            ("窗口", [
                ("最小化", "performMiniaturize:", "m", [.command]),
                ("缩放", "performZoom:", "", [])
            ])
        ]
        let selfActions: Set<String> = [
            "newWindow:", "choose:", "pasteContent:", "saveFile:", "saveCopy:",
            "readMode:", "liveMode:", "sourceMode:", "undo:", "redo:",
            "openFind:", "findNext:", "findPrevious:", "toggleOutline:",
            "zoomIn:", "zoomOut:", "zoomReset:"
        ]
        for (name, items) in menus {
            let menu = NSMenu(title: name)
            bar.addItem(withTitle: name, action: nil, keyEquivalent: "").submenu = menu
            for (title, action, key, mods) in items {
                if title == "-" { menu.addItem(.separator()); continue }
                let item = menu.addItem(withTitle: title, action: Selector(action), keyEquivalent: key)
                if !mods.isEmpty { item.keyEquivalentModifierMask = mods }
                if selfActions.contains(action) { item.target = self }
            }
        }
        NSApp.mainMenu = bar
    }

    @discardableResult
    func makeWindow(opening url: URL? = nil) -> WindowSession {
        let model = Model(store: store)
        model.openInNewWindow = { [weak self] target in
            self?.openInWindow(target, forceNew: true)
        }
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1160, height: 760),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.delegate = self
        window.isReleasedWhenClosed = false
        window.title = "MarkTrail"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.contentView = NSHostingView(rootView: WindowView(model: model))

        if let prev = activeSession?.window {
            let origin = NSPoint(x: prev.frame.origin.x + 28, y: prev.frame.origin.y - 28)
            window.setFrame(NSRect(origin: origin, size: prev.frame.size), display: false)
        } else {
            window.center()
            window.setFrameAutosaveName("Reader")
        }

        let session = WindowSession(model: model, window: window)
        sessions.append(session)
        if let url { model.open(url) }
        show(window)
        return session
    }

    func openInWindow(_ input: URL, forceNew: Bool = false) {
        let url = input.standardizedFileURL
        guard url.isFileURL, url.markdown else {
            let session = activeSession ?? makeWindow()
            session.model.open(url)
            show(session.window)
            return
        }
        if !forceNew, let existing = sessions.first(where: { $0.model.current == url }) {
            show(existing.window)
            return
        }
        if !forceNew, let empty = sessions.first(where: { $0.model.current == nil }) {
            empty.model.open(url)
            show(empty.window)
            return
        }
        makeWindow(opening: url)
    }

    func show(_ window: NSWindow) {
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc func newWindow(_ sender: Any?) { makeWindow() }
    @objc func choose(_ sender: Any?) { (activeModel ?? makeWindow().model).choose() }
    @objc func readMode(_ sender: Any?) { activeModel?.finishEditing() }
    @objc func liveMode(_ sender: Any?) { activeModel?.beginEditing(live: true) }
    @objc func sourceMode(_ sender: Any?) { activeModel?.beginEditing() }
    @objc func saveFile(_ sender: Any?) { activeModel?.saveDocument() }
    @objc func saveCopy(_ sender: Any?) { activeModel?.saveCopy() }
    @objc func openFind(_ sender: Any?) { activeModel?.openFind() }
    @objc func findNext(_ sender: Any?) { activeModel?.runFind(step: 1) }
    @objc func findPrevious(_ sender: Any?) { activeModel?.runFind(step: -1) }
    @objc func toggleOutline(_ sender: Any?) {
        guard let model = activeModel, !model.outline.isEmpty else { return }
        model.showOutline.toggle()
    }
    @objc func zoomIn(_ sender: Any?) { store.adjustZoom(0.1) }
    @objc func zoomOut(_ sender: Any?) { store.adjustZoom(-0.1) }
    @objc func zoomReset(_ sender: Any?) { store.resetZoom() }

    @objc func pasteContent(_ sender: Any?) {
        if let session = activeSession, NSApp.keyWindow === session.window,
           session.model.liveEditing, let editor = session.model.editor,
           let focus = session.window.firstResponder as? NSView,
           (focus === editor.web || focus.isDescendant(of: editor.web)),
           editor.pasteImage(from: .general) { return }
        NSApp.sendAction(#selector(NSText.paste(_:)), to: nil, from: sender)
    }

    @objc func undo(_ sender: Any?) { performHistory(false) }
    @objc func redo(_ sender: Any?) { performHistory(true) }
    func performHistory(_ redo: Bool) {
        if let text = activeSession?.window.firstResponder as? NSTextView {
            if redo { text.undoManager?.redo() } else { text.undoManager?.undo() }
        } else { activeModel?.editor?.command(redo) }
    }

    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        guard let model = activeModel else {
            return item.action == #selector(newWindow) || item.action == #selector(choose)
        }
        switch item.action {
        case #selector(sourceMode), #selector(liveMode): return model.stamp != nil && model.problem == nil
        case #selector(readMode), #selector(saveCopy): return model.editor != nil
        case #selector(saveFile): return model.dirty || model.conflict
        case #selector(undo), #selector(redo): return model.editor != nil || activeSession?.window.firstResponder is NSTextView
        case #selector(openFind): return model.current != nil && model.problem == nil
        case #selector(findNext), #selector(findPrevious): return model.showFind && !model.findQuery.isEmpty
        case #selector(toggleOutline): return !model.outline.isEmpty
        case #selector(zoomIn): return store.zoom < 1.74
        case #selector(zoomOut): return store.zoom > 0.76
        case #selector(zoomReset): return abs(store.zoom - 1.0) > 0.01
        default: return true
        }
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        guard let session = sessions.first(where: { $0.window === sender }) else { return true }
        return session.model.finishEditing()
    }

    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow,
              let idx = sessions.firstIndex(where: { $0.window === window }) else { return }
        sessions[idx].model.cleanup()
        sessions.remove(at: idx)
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        for session in sessions {
            if session.model.dirty { show(session.window) }
            if !session.model.finishEditing() { return .terminateCancel }
        }
        return .terminateNow
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        if sessions.isEmpty { makeWindow() }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if let top = activeSession?.window { show(top) }
        else { makeWindow() }
        return true
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls { openInWindow(url) }
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        store.scan()
    }
}

@main struct MarkTrail {
    @MainActor static func main() {
        let app = NSApplication.shared
        let delegate = Delegate()
        app.setActivationPolicy(.regular)
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }
}

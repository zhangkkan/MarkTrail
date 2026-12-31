import SwiftUI

@MainActor final class Delegate: NSObject, NSApplicationDelegate, NSWindowDelegate, NSMenuItemValidation {
    lazy var model = Model()
    var window: NSWindow!
    func applicationWillFinishLaunching(_ notification: Notification) {
        let bar = NSMenu()
        for (name,items) in [
            ("MarkTrail",[("隐藏 MarkTrail","hide:","h"),("退出 MarkTrail","terminate:","q")]),
            ("文件",[("打开…","choose:","o"),("保存","saveFile:","s"),("另存为…","saveCopy:","S"),("关闭窗口","performClose:","w")]),
            ("编辑",[("撤销","undo:","z"),("重做","redo:","Z"),("剪切","cut:","x"),("复制","copy:","c"),("粘贴","pasteContent:","v"),("全选","selectAll:","a")]),
            ("视图",[("阅读模式","readMode:","1"),("实时编辑","liveMode:","2"),("源码编辑","sourceMode:","3")]),
            ("窗口",[("最小化","performMiniaturize:","m"),("缩放","performZoom:","")])
        ] {
            let menu = NSMenu(title:name)
            bar.addItem(withTitle:name,action:nil,keyEquivalent:"").submenu = menu
            for (title,action,key) in items {
                let item = menu.addItem(withTitle:title,action:Selector(action),keyEquivalent:key)
                if key == "Z" || key == "S" {
                    item.keyEquivalent = key.lowercased()
                    item.keyEquivalentModifierMask = [.command,.shift]
                }
                if ["choose:","pasteContent:","saveFile:","saveCopy:","readMode:","liveMode:","sourceMode:","undo:","redo:"].contains(action) { item.target = self }
            }
        }
        NSApp.mainMenu = bar
        window = NSWindow(contentRect:NSRect(x:0,y:0,width:1160,height:760),styleMask:[.titled,.closable,.miniaturizable,.resizable,.fullSizeContentView],backing:.buffered,defer:false)
        window.delegate = self
        window.isReleasedWhenClosed = false
        window.title = "MarkTrail"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.contentView = NSHostingView(rootView:WindowView(model:model))
        window.center()
        window.setFrameAutosaveName("Reader")
    }
    @objc func choose(_ sender: Any?) { model.choose() }
    @objc func readMode(_ sender: Any?) { model.finishEditing() }
    @objc func liveMode(_ sender: Any?) { model.beginEditing(live:true) }
    @objc func sourceMode(_ sender: Any?) { model.beginEditing() }
    @objc func saveFile(_ sender: Any?) { model.saveDocument() }
    @objc func saveCopy(_ sender: Any?) { model.saveCopy() }
    @objc func pasteContent(_ sender: Any?) {
        if NSApp.keyWindow === window, model.liveEditing, let editor = model.editor,
           let focus = window.firstResponder as? NSView,
           (focus === editor.web || focus.isDescendant(of:editor.web)),
           editor.pasteImage(from:.general) { return }
        NSApp.sendAction(#selector(NSText.paste(_:)), to:nil, from:sender)
    }
    @objc func undo(_ sender: Any?) { performHistory(false) }
    @objc func redo(_ sender: Any?) { performHistory(true) }
    func performHistory(_ redo: Bool) {
        if let text = window.firstResponder as? NSTextView {
            if redo { text.undoManager?.redo() } else { text.undoManager?.undo() }
        } else { model.editor?.command(redo) }
    }
    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        switch item.action {
        case #selector(sourceMode), #selector(liveMode): return model.stamp != nil && model.problem == nil
        case #selector(readMode), #selector(saveCopy): return model.editor != nil
        case #selector(saveFile): return model.dirty || model.conflict
        case #selector(undo), #selector(redo): return model.editor != nil || window.firstResponder is NSTextView
        default: return true
        }
    }
    func windowShouldClose(_ sender: NSWindow) -> Bool { model.finishEditing() }
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        model.finishEditing() ? .terminateNow : .terminateCancel
    }
    func show() {
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps:true)
    }
    func applicationDidFinishLaunching(_ notification: Notification) { show() }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool { show(); return true }
    func application(_ application: NSApplication, open urls: [URL]) {
        model.openAll(urls)
        show()
    }
    func applicationDidBecomeActive(_ notification: Notification) { model.scan() }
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

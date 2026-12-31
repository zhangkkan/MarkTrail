import SwiftUI

struct Sidebar: View {
    @ObservedObject var model: Model
    @AppStorage("frequent") var frequent = false
    @State var confirm = false
    let names = ["今天","昨天","最近 7 天","最近 30 天","更早"]
    var body: some View {
        let all = model.history.entries
        let rows = model.history.sorted(model.query, frequent: frequent)
        let rest = rows.filter { !$0.pinned }
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                HStack {
                    Image(systemName:"magnifyingglass").foregroundStyle(.secondary)
                    TextField("搜索标题、文件名或路径",text:$model.query).textFieldStyle(.plain)
                    if !model.query.isEmpty {
                        Button { model.query = "" } label: { Image(systemName:"xmark.circle.fill") }.buttonStyle(.plain)
                    }
                }.padding(7).background(.quaternary,in:RoundedRectangle(cornerRadius:8))
                Menu {
                    Text("共 \(all.count) 篇 · 近 7 天 \(all.filter { $0.age(model.now) < 7 }.count) 篇")
                    Divider()
                    Picker("排序",selection:$frequent) {
                        Text("按最近打开").tag(false)
                        Text("按打开频次").tag(true)
                    }.pickerStyle(.inline)
                    Divider()
                    Button("清理失效记录（\(model.missing.count)）") { confirm = true }
                        .disabled(model.missing.isEmpty)
                } label: { Image(systemName:"arrow.up.arrow.down") }
                .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
                .help("阅读统计、排序与清理")
            }.padding(.horizontal,12).padding(.top,12).padding(.bottom,4)
            ScrollView {
                VStack(alignment:.leading,spacing:4) {
                    group("已置顶",rows.filter(\.pinned))
                    if frequent { group("按打开频次",rest) }
                    else {
                        ForEach(0..<5, id:\.self) { i in group(names[i],rest.filter { $0.group(model.now) == i }) }
                    }
                    if rows.isEmpty {
                        Text(all.isEmpty ? "打开文件后，阅读记录会出现在这里" : "没有匹配的记录").font(.callout).foregroundStyle(.secondary).padding()
                    }
                }.padding(.horizontal,9).padding(.bottom,12)
            }
        }.frame(width:285).background(.regularMaterial)
        .alert("清理失效记录？",isPresented:$confirm) {
            Button("取消",role:.cancel){}
            Button("清理",role:.destructive) {
                model.remove(Set(model.missing.filter { !FileManager.default.fileExists(atPath:$0) }))
            }
        } message: { Text("仅移除历史记录。请先确认外接磁盘已连接。") }
    }
    @ViewBuilder func group(_ label: String,_ rows:[Entry]) -> some View {
        if !rows.isEmpty {
            VStack(alignment:.leading,spacing:4) {
                Text(label).font(.caption.bold()).foregroundStyle(.secondary).padding(.leading,8).padding(.top,10)
                ForEach(rows) { row in
                    let gone = model.missing.contains(row.path)
                    let selected = model.current?.path == row.path
                    HStack(spacing:4) {
                        Button { model.open(row.url) } label: {
                            VStack(alignment:.leading,spacing:5) {
                                Text(row.title.isEmpty ? row.name : row.title)
                                    .font(.callout.weight(.medium))
                                    .multilineTextAlignment(.leading)
                                    .lineLimit(3)
                                    .fixedSize(horizontal:false, vertical:true)
                                Text(row.folder + " / " + row.name)
                                    .lineLimit(1).truncationMode(.middle).foregroundStyle(.secondary)
                                if gone { Text("文件不存在").foregroundStyle(.secondary) }
                            }.font(.caption).frame(maxWidth:.infinity,alignment:.leading).contentShape(Rectangle())
                        }.buttonStyle(.plain).opacity(gone ? 0.5 : 1)
                        Button { model.pin(row) } label: {
                            Image(systemName:row.pinned ? "star.fill":"star")
                                .id(row.pinned)
                                .foregroundStyle(row.pinned ? Color.orange : Color.secondary.opacity(0.45))
                                .frame(width:24,height:24)
                                .contentShape(Rectangle())
                        }.buttonStyle(.plain).help(row.pinned ? "取消置顶":"置顶")
                    }.padding(.leading,9).padding(.trailing,4).padding(.vertical,8)
                    .background(selected ? Color.accentColor.opacity(0.14) : .clear,in:RoundedRectangle(cornerRadius:9))
                    .help(row.path)
                    .contextMenu {
                        Button("在新窗口中打开") { model.openInNewWindow?(row.url) }.disabled(gone)
                        Button(row.pinned ? "取消置顶":"置顶") { model.pin(row) }
                        Divider()
                        Button("在 VS Code 中打开") { model.edit(row.url) }.disabled(gone)
                        Button("在 Finder 中显示") { NSWorkspace.shared.activateFileViewerSelecting([row.url]) }.disabled(gone)
                        Button("在 QSpace Pro 中显示") { model.revealInQSpace(row.url) }.disabled(gone)
                        TerminalActions(model:model, url:row.url, missing:gone)
                        Divider()
                        CopyPaths(model:model, url:row.url)
                        Divider()
                        Button("从历史记录中移除",role:.destructive) { model.remove([row.path]) }
                    }
                }
            }.id(label)
        }
    }
}

struct TerminalActions: View {
    let model: Model
    let url: URL
    let missing: Bool

    var body: some View {
        Button("在终端中打开所在目录") { model.terminal(url) }
        Button("在终端中用 Vim 编辑") { model.vim(url) }.disabled(missing)
    }
}

struct CopyPaths: View {
    let model: Model
    let url: URL

    var body: some View {
        Button("复制文件路径") { model.copy(url.path) }
        Button("复制所在目录路径") { model.copy(url.deletingLastPathComponent().path) }
        Button("复制文件名") { model.copy(url.lastPathComponent) }
    }
}

struct ModePicker: View {
    @ObservedObject var model: Model
    var body: some View {
        Picker("文档模式", selection:Binding(
            get: { model.editor == nil ? 1 : (model.liveEditing ? 2 : 3) },
            set: { mode in
                if mode == 1 { model.finishEditing() }
                else { model.beginEditing(live:mode == 2) }
            }
        )) {
            Image(systemName:"book").accessibilityLabel("阅读").tag(1)
            Image(systemName:"square.and.pencil").accessibilityLabel("实时编辑").tag(2)
            Image(systemName:"chevron.left.forwardslash.chevron.right").accessibilityLabel("源码编辑").tag(3)
        }.labelsHidden().pickerStyle(.segmented).fixedSize()
        .disabled(model.problem != nil || model.stamp == nil)
        .help("阅读 ⌘1　实时编辑 ⌘2　源码编辑 ⌘3")
    }
}

private final class TitlebarDragView: NSView {
    let barHeight: CGFloat = 42
    override var mouseDownCanMoveWindow: Bool { true }
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        centerTrafficLights()
    }
    override func layout() {
        super.layout()
        centerTrafficLights()
    }
    override func mouseDown(with event: NSEvent) {
        if event.clickCount == 2 { window?.performZoom(nil) }
        else { window?.performDrag(with: event) }
    }
    private func centerTrafficLights() {
        guard let window, !window.styleMask.contains(.fullScreen) else { return }
        let buttons: [NSWindow.ButtonType] = [.closeButton, .miniaturizeButton, .zoomButton]
        for type in buttons {
            guard let btn = window.standardWindowButton(type), let container = btn.superview else { continue }
            let targetY = container.isFlipped
                ? (barHeight - btn.frame.height) / 2
                : container.bounds.height - (barHeight + btn.frame.height) / 2
            if abs(btn.frame.origin.y - targetY) > 0.5 {
                btn.setFrameOrigin(NSPoint(x: btn.frame.origin.x, y: targetY))
            }
        }
    }
}

private struct TitlebarBackground: NSViewRepresentable {
    func makeNSView(context: Context) -> TitlebarDragView { TitlebarDragView() }
    func updateNSView(_ nsView: TitlebarDragView, context: Context) {}
}

struct OutlinePopover: View {
    @ObservedObject var model: Model
    var body: some View {
        let minLevel = model.outline.map(\.level).min() ?? 1
        VStack(alignment: .leading, spacing: 0) {
            Text("文档大纲")
                .font(.caption.bold())
                .foregroundStyle(.secondary)
                .padding(.horizontal, 12)
                .padding(.top, 10)
                .padding(.bottom, 6)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(model.outline) { item in
                        let indent = CGFloat(max(0, item.level - minLevel)) * 12
                        Button { model.jumpToHeading(item) } label: {
                            Text(item.text)
                                .font(item.level <= minLevel ? .callout.weight(.medium) : .callout)
                                .foregroundStyle(item.level <= minLevel ? .primary : .secondary)
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.leading, 10 + indent)
                                .padding(.trailing, 10)
                                .padding(.vertical, 5)
                                .contentShape(Rectangle())
                        }.buttonStyle(.plain)
                    }
                }.padding(.vertical, 6)
            }
        }
        .frame(width: 280)
        .frame(maxHeight: 420)
    }
}

struct FindBar: View {
    @ObservedObject var model: Model
    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
                .font(.caption)
            TextField("在文档中查找…", text: $model.findQuery)
                .textFieldStyle(.plain)
                .font(.callout)
                .frame(width: 170)
                .focused($focused)
                .onChange(of: model.findQuery) { _, _ in model.runFind(step: 0) }
                .onSubmit { model.runFind(step: 1) }
            if !model.findQuery.isEmpty {
                Text(model.findTotal > 0 ? "\(model.findCurrent)/\(model.findTotal)" : "无匹配")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(model.findTotal > 0 ? Color.secondary : Color.orange)
                    .fixedSize()
            }
            Button { model.runFind(step: -1) } label: {
                Image(systemName: "chevron.up").frame(width: 20, height: 20).contentShape(Rectangle())
            }.buttonStyle(.plain).disabled(model.findTotal == 0).help("上一个 ⇧⌘G")
            Button { model.runFind(step: 1) } label: {
                Image(systemName: "chevron.down").frame(width: 20, height: 20).contentShape(Rectangle())
            }.buttonStyle(.plain).disabled(model.findTotal == 0).help("下一个 ⌘G")
            Button { model.closeFind() } label: {
                Image(systemName: "xmark").font(.caption).frame(width: 20, height: 20).contentShape(Rectangle())
            }.buttonStyle(.plain).keyboardShortcut(.escape, modifiers: []).help("关闭查找 Esc")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.primary.opacity(0.12), lineWidth: 1))
        .shadow(color: .black.opacity(0.12), radius: 8, y: 3)
        .onAppear {
            DispatchQueue.main.async { focused = true }
        }
    }
}

struct WindowView: View {
    @ObservedObject var model: Model
    @State var targeted = false
    var body: some View {
        VStack(spacing:0) {
            ZStack {
                TitlebarBackground()
                HStack(spacing:10) {
                    Button { model.sidebar.toggle() } label: {
                        Image(systemName:"sidebar.left").font(.system(size:16)).frame(width:28,height:28).contentShape(Rectangle())
                    }.help("切换侧边栏")
                    Button { model.choose() } label: {
                        Image(systemName:"folder.badge.plus").font(.system(size:16)).frame(width:28,height:28).contentShape(Rectangle())
                    }.help("打开文件 ⌘O")
                    if let url = model.current {
                        HStack(spacing:5) {
                            Text(url.deletingLastPathComponent().lastPathComponent).foregroundStyle(.secondary)
                            Text("/").foregroundStyle(.tertiary)
                            Text(url.lastPathComponent).fontWeight(.medium)
                        }.font(.callout).lineLimit(1).truncationMode(.middle).padding(.leading,4).help(url.path)
                    } else {
                        Text("MarkTrail").font(.callout.weight(.medium)).foregroundStyle(.secondary).padding(.leading,4)
                    }
                    Spacer(minLength:12)
                    if let url = model.current {
                        if model.editor != nil {
                            if model.dirty || model.conflict {
                                Button { model.saveDocument() } label: {
                                    Label(model.conflict ? "另存为…" : "保存 •",systemImage:"square.and.arrow.down")
                                        .font(.caption.weight(.medium))
                                        .padding(.horizontal,8).padding(.vertical,4)
                                        .background(.quaternary,in:Capsule())
                                }.help("保存 ⌘S")
                            } else {
                                Text("已保存").font(.caption).foregroundStyle(.tertiary)
                            }
                        }
                        if model.liveEditing {
                            Menu {
                                Button("插入表格") { model.editor?.insertBlock("table") }
                                Button("插入代码块") { model.editor?.insertBlock("code") }
                                Button("插入 Mermaid 图表") { model.editor?.insertBlock("mermaid") }
                                Divider()
                                Button("粘贴图片") {
                                    if model.editor?.pasteImage(from:.general) != true { model.notice = "剪贴板中没有图片。" }
                                }
                            } label: {
                                Image(systemName:"plus").font(.system(size:16)).frame(width:28,height:28).contentShape(Rectangle())
                            }
                            .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().help("插入内容")
                        }
                        if !model.outline.isEmpty {
                            Button { model.showOutline.toggle() } label: {
                                Image(systemName:"list.bullet.indent").font(.system(size:16)).frame(width:28,height:28).contentShape(Rectangle())
                            }
                            .help("文档大纲 ⇧⌘O")
                            .popover(isPresented:$model.showOutline, arrowEdge:.bottom) {
                                OutlinePopover(model:model)
                            }
                        }
                        ModePicker(model:model)
                        Menu {
                            if let stamp = model.stamp {
                                Text("更新于 \(stamp.date.formatted(date:.numeric,time:.shortened))")
                                Divider()
                            }
                            Button("页内查找…") { model.openFind() }
                            Button("在新窗口中打开") { model.openInNewWindow?(url) }
                            Menu("缩放（\(Int((model.zoom * 100).rounded()))%）") {
                                Button("放大") { model.zoomIn() }.disabled(model.zoom >= 1.74)
                                Button("缩小") { model.zoomOut() }.disabled(model.zoom <= 0.76)
                                Button("实际大小 (100%)") { model.zoomReset() }.disabled(abs(model.zoom - 1.0) <= 0.01)
                            }
                            Divider()
                            Button("在 VS Code 中打开") { model.edit(url) }
                            Button("在 Finder 中显示") { NSWorkspace.shared.activateFileViewerSelecting([url]) }
                            Button("在 QSpace Pro 中显示") { model.revealInQSpace(url) }
                                .disabled(model.missing.contains(url.path))
                            TerminalActions(model:model, url:url, missing:model.missing.contains(url.path))
                            Divider()
                            Button("复制全文") { model.copy(model.editor == nil ? model.source : model.draft) }
                                .disabled(model.problem != nil)
                            CopyPaths(model:model, url:url)
                        } label: {
                            Image(systemName:"ellipsis").font(.system(size:16)).frame(width:28,height:28).contentShape(Rectangle())
                        }
                        .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().help("更多操作")
                    }
                }.buttonStyle(.plain).padding(.leading,76).padding(.trailing,12)
            }.frame(height:42)
            Divider()
            HStack(spacing:0) {
                if model.sidebar { Sidebar(model:model); Divider() }
                ZStack {
                    Preview(reader:model.reader).opacity(model.current == nil || model.problem != nil || model.stamp == nil ? 0:1)
                        .opacity(model.editor == nil ? 1:0).allowsHitTesting(model.editor == nil)
                    if let editor = model.editor {
                        VStack(spacing:0) {
                            if model.conflict {
                                HStack {
                                    Image(systemName:"exclamationmark.triangle")
                                    Text("原文件已变更或无法读取，已保留本地内容。")
                                    Spacer()
                                    Button("返回阅读") { model.finishEditing() }
                                    Button("另存为…") { model.saveCopy() }
                                }.padding(10).background(Color.orange.opacity(0.14))
                            }
                            SourcePane(editor:editor).id(ObjectIdentifier(editor))
                        }
                    } else if model.current == nil || model.problem != nil {
                        VStack(spacing:16) {
                            Image(systemName:model.problem == nil ? "book.pages":"doc.badge.ellipsis").font(.system(size:52,weight:.light)).foregroundStyle(.teal)
                            Text(model.problem == nil ? "MarkTrail":"无法读取文档").font(.largeTitle.bold())
                            Text(model.problem ?? "将 Markdown 文件拖到这里，或按 ⌘O 打开").foregroundStyle(.secondary)
                            Button("打开文件…") { model.choose() }.controlSize(.large).buttonStyle(.borderedProminent)
                        }.padding()
                    } else if model.stamp == nil { ProgressView() }
                }.frame(maxWidth:.infinity,maxHeight:.infinity)
                .overlay(alignment:.topTrailing) {
                    if model.showFind {
                        FindBar(model:model).padding(.top,10).padding(.trailing,14)
                    }
                }
            }
        }.ignoresSafeArea(.container, edges: .top)
        .frame(minWidth:850,minHeight:510)
        .overlay { if targeted { RoundedRectangle(cornerRadius:12).stroke(.teal,lineWidth:4).allowsHitTesting(false) } }
        .dropDestination(for:URL.self) { urls,_ in
            let docs = urls.filter { $0.isFileURL && $0.markdown }
            if !docs.isEmpty { model.openAll(docs) }
            return !docs.isEmpty
        } isTargeted: { targeted = $0 }
        .alert("MarkTrail",isPresented:Binding(get:{ model.notice != nil },set:{ if !$0 { model.notice=nil } })) {
            Button("好"){}
        } message: { Text(model.notice ?? "") }
    }
}

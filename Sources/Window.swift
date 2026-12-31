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
                LazyVStack(alignment:.leading,spacing:4) {
                    group("已置顶",rows.filter(\.pinned))
                    if frequent { group("按打开频次",rest) }
                    else {
                        ForEach(0..<5) { i in group(names[i],rest.filter { $0.group(model.now) == i }) }
                    }
                    if rows.isEmpty {
                        Text(all.isEmpty ? "打开文件后，阅读记录会出现在这里" : "没有匹配的记录").font(.callout).foregroundStyle(.secondary).padding()
                    }
                }.padding(.horizontal,9)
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
                        Image(systemName:row.pinned ? "star.fill":"star").foregroundStyle(row.pinned ? Color.orange : Color.secondary.opacity(0.5))
                    }.buttonStyle(.plain).help(row.pinned ? "取消置顶":"置顶")
                }.padding(9).background(selected ? Color.accentColor.opacity(0.14) : .clear,in:RoundedRectangle(cornerRadius:9))
                .help(row.path)
                .contextMenu {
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

struct WindowView: View {
    @ObservedObject var model: Model
    @State var targeted = false
    var body: some View {
        VStack(spacing:0) {
            HStack(spacing:16) {
                Button { model.sidebar.toggle() } label: { Image(systemName:"sidebar.left") }.help("切换侧边栏")
                Button { model.choose() } label: { Image(systemName:"folder.badge.plus") }.help("打开文件 ⌘O")
                if let url = model.current {
                    VStack(alignment:.leading,spacing:2) {
                        Text(url.lastPathComponent).fontWeight(.semibold)
                        Text(url.deletingLastPathComponent().path).font(.caption).foregroundStyle(.secondary)
                    }.lineLimit(1).truncationMode(.middle).help(url.path)
                    Spacer()
                    if model.editor != nil {
                        Button { model.saveDocument() } label: {
                            Label(model.conflict ? "另存为…" : (model.dirty ? "保存 •" : "已保存"),systemImage:"square.and.arrow.down")
                        }.disabled(!model.dirty && !model.conflict).help("保存 ⌘S")
                    } else if let stamp = model.stamp {
                        Text(stamp.date.formatted(date:.numeric,time:.shortened)).font(.caption).foregroundStyle(.secondary).help("修改时间")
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
                        } label: { Image(systemName:"plus.circle") }
                        .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().help("插入内容")
                    }
                    ModePicker(model:model)
                    Button { model.edit(url) } label: { Label("VS Code",systemImage:"chevron.left.forwardslash.chevron.right") }
                    Button { NSWorkspace.shared.activateFileViewerSelecting([url]) } label: { Image(systemName:"folder") }.help("在 Finder 中显示")
                    Button { model.revealInQSpace(url) } label: {
                        if let app = Model.qspaceApp {
                            Image(nsImage:NSWorkspace.shared.icon(forFile:app.path))
                                .resizable().frame(width:20,height:20)
                        } else {
                            Image(systemName:"square.grid.2x2")
                        }
                    }.help("在 QSpace Pro 中显示").accessibilityLabel("在 QSpace Pro 中显示")
                    .disabled(model.missing.contains(url.path))
                    Menu {
                        TerminalActions(model:model, url:url, missing:model.missing.contains(url.path))
                    } label: { Image(systemName:"terminal") }
                    .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().help("终端与 Vim")
                    Menu {
                        Button("复制全文") { model.copy(model.editor == nil ? model.source : model.draft) }.disabled(model.problem != nil)
                        CopyPaths(model:model, url:url)
                    } label: { Image(systemName:"doc.on.doc") }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().help("复制")
                } else { Spacer() }
            }.buttonStyle(.plain).padding(.horizontal,18).frame(height:55)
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
            }
        }.frame(minWidth:850,minHeight:510)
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

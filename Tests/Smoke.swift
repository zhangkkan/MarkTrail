import AppKit
import WebKit

@main struct Smoke {
    @MainActor static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        Task { @MainActor in
            let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            try! FileManager.default.createDirectory(at: dir, withIntermediateDirectories:true)
            let unusual = dir.appendingPathComponent("中文 ' \" \\ $() ; test.md")
            let script = VimCommand.script(for: unusual)!
            var scriptError: NSDictionary?
            precondition(NSAppleScript(source: script)!.compileAndReturnError(&scriptError), "\(String(describing: scriptError))")
            // Evaluate only the string-building portion, without sending an event to Terminal.
            let pure = script.components(separatedBy: "tell application")[0] + "return commandText"
            let command = NSAppleScript(source: pure)!.executeAndReturnError(&scriptError).stringValue
            func quote(_ path: String) -> String { "'" + path.replacingOccurrences(of: "'", with: "'\\''") + "'" }
            precondition(command == "cd -- " + quote(dir.path) + " && /usr/bin/vim -- " + quote(unusual.path))
            precondition(VimCommand.script(for: dir.appendingPathComponent("bad\nname.md")) == nil)
            precondition(NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Terminal") != nil)
            print("Terminal and Vim command tests passed")
            let model = Model(storage:dir.appendingPathComponent("test.json"))
            let file = dir.appendingPathComponent("测试 1.md")
            try! Data("<svg xmlns='http://www.w3.org/2000/svg' width='12' height='10'></svg>".utf8).write(to:dir.appendingPathComponent("test.svg"))
            try! """
            # **Hello** world
            - [x] Done

            |A|B|
            |---|---|
            |1|2|

            ![image](test.svg)

            ```javascript
            const x = 1
            ```

            ```mermaid
            graph LR
              A --> B
            ```
            """.write(to:file,atomically:true,encoding:.utf8)
            let other = dir.appendingPathComponent("other.markdown")
            try! "# Earlier".write(to:other,atomically:true,encoding:.utf8)
            model.open(other)
            model.open(file)
            let web = model.reader.web
            var state = ""
            for _ in 0..<80 {
                try? await Task.sleep(for:.milliseconds(200))
                state = (try? await web.evaluateJavaScript("""
                  [document.querySelector('h1')?.textContent,!!document.querySelector('table'),!!document.querySelector('input:checked'),!!document.querySelector('.hljs-keyword'),document.images[0]?.naturalWidth,!!document.querySelector('.diagram svg'),document.querySelector('.language-mermaid')?.title].join('|')
                """) as? String) ?? "loading"
                if state.hasPrefix("Hello world|true|true|true|12|true") { break }
            }
            print(state,model.problem ?? "")
            let passed = state.hasPrefix("Hello world|true|true|true|12|true") && model.history.entries.last?.title == "Hello world" && model.history.entries.first?.title == "Earlier"
            try! "# Updated".write(to:file,atomically:true,encoding:.utf8)
            try? await Task.sleep(for:.seconds(2))
            let updated = model.history.entries.last
            print(updated?.title ?? "missing",updated?.count ?? 0)
            model.timer?.invalidate()
            precondition(model.editor == nil && !model.dirty)
            let unloaded = try! await web.evaluateJavaScript("typeof window.editor") as! String
            precondition(unloaded == "undefined")
            model.beginEditing()
            let editor = model.editor!
            for _ in 0..<60 {
                if editor.ready { break }
                try? await Task.sleep(for:.milliseconds(100))
            }
            precondition(editor.ready, "Editor did not load")
            func run(_ js: String) async {
                _ = try! await editor.web.evaluateJavaScript(js + "; true")
                try? await Task.sleep(for:.milliseconds(100))
            }
            await run("editor.insert('新')")
            precondition(model.dirty && model.draft == "新# Updated")
            await run("editor.undo()")
            precondition(!model.dirty && model.draft == "# Updated")
            await run("editor.redo()")
            precondition(model.dirty && model.saveDocument())
            let saved = try! String(contentsOf:file,encoding:.utf8)
            precondition(saved == "新# Updated" && !model.dirty)
            precondition(model.history.entries.last?.count == 1)
            await run("editor.undo()")
            precondition(model.dirty && model.draft == "# Updated")
            await run("editor.redo()")
            precondition(!model.dirty)
            let external = "\u{feff}# 原文\r\n\r\n第二段\n"
            try! Data(external.utf8).write(to:file, options:.atomic)
            model.diskChanged(file)
            try? await Task.sleep(for:.milliseconds(300))
            precondition(model.source == external && !model.dirty, "source=\(model.source.debugDescription) dirty=\(model.dirty) conflict=\(model.conflict) ready=\(editor.ready) reloading=\(editor.reloading)")
            await run("editor.insert('甲')")
            precondition(model.saveDocument())
            let changed = try! Data(contentsOf:file)
            precondition(changed == Data(model.draft.utf8) && model.draft.replacingOccurrences(of:"甲",with:"") == external)
            try? await Task.sleep(for:.milliseconds(200))
            let heading = try! await web.evaluateJavaScript("document.querySelector('article').innerText") as! String
            precondition(heading.contains("甲") && model.history.entries.last?.count == 1)
            await run("editor.insert('乙')")
            let pending = model.draft
            try! "# Concurrent".write(to:file,atomically:true,encoding:.utf8)
            precondition(!model.saveDocument() && model.conflict)
            let onDisk = try! String(contentsOf:file,encoding:.utf8)
            precondition(onDisk == "# Concurrent" && model.draft == pending)
            model.stopEditing()
            model.open(file,refresh:true)
            try? await Task.sleep(for:.milliseconds(400))
            precondition(model.source == onDisk && model.editor == nil)
            model.beginEditing()
            for _ in 0..<60 {
                if model.editor?.ready == true { break }
                try? await Task.sleep(for:.milliseconds(100))
            }
            precondition(model.finishEditing() && model.editor == nil && model.source == onDisk)
            precondition(model.history.entries.last?.count == 1)
            let liveText = """
            开头

            # 实时标题

            **粗体** 和 *斜体*、~~删除~~、`code`、[链接](https://example.com)

            > 引用

            - [ ] 任务
            - 普通列表

            ![图片](test.svg)

            |甲|乙|
            |---|---|
            |一|二|

            ```swift
            let x = 1
            ```
            """
            try! liveText.write(to:file,atomically:true,encoding:.utf8)
            model.open(file,refresh:true)
            try? await Task.sleep(for:.milliseconds(300))
            model.beginEditing(live:true)
            let liveEditor = model.editor!
            liveEditor.web.frame = NSRect(x:0,y:0,width:900,height:1200)
            for _ in 0..<60 {
                if liveEditor.ready { break }
                try? await Task.sleep(for:.milliseconds(100))
            }
            precondition(liveEditor.ready, "Live mode failed: \(model.notice ?? "")")
            func js(_ code:String) async -> String {
                try? await Task.sleep(for:.milliseconds(200))
                return try! await liveEditor.web.evaluateJavaScript(code) as! String
            }
            for _ in 0..<12 {
                if await js("String(document.querySelector('.mt-preview img')?.naturalWidth)") == "12" { break }
            }
            let imageStatus = await js("document.querySelector('.mt-preview img')?.src + ' complete=' + document.querySelector('.mt-preview img')?.complete")
            let snapshot = await js("""
            ['.mt-live','.mt-h1','.mt-strong','.mt-em','.mt-strike','.mt-code','.mt-link','.mt-quote','input[type=checkbox]','table','.mt-block'].map(s=>document.querySelector(s)?.textContent??'missing').join('|')+'|'+document.querySelector('.mt-preview img')?.naturalWidth
            """)
            precondition(snapshot.contains("|实时标题|粗体|斜体|删除|code|链接|引用|") && snapshot.hasSuffix("|12") && !snapshot.contains("missing"),snapshot + imageStatus)
            precondition(!model.dirty)
            _ = await js("""
            document.querySelector('.cm-content').dispatchEvent(new KeyboardEvent('keydown',
              {key:'b',code:'KeyB',metaKey:true,bubbles:true,cancelable:true}))
            editor.insert('标题')
            'ok'
            """)
            try? await Task.sleep(for:.milliseconds(150))
            precondition(model.draft.hasPrefix("**标题**开头"),model.draft)
            model.beginEditing()
            _ = await js("editor.insert('字'); 'ok'")
            try? await Task.sleep(for:.milliseconds(150))
            precondition(model.draft.hasPrefix("**标题字**开头"),model.draft)
            for _ in 0..<4 {
                if !model.dirty { break }
                liveEditor.command(false)
                try? await Task.sleep(for:.milliseconds(100))
            }
            precondition(!model.dirty)
            model.beginEditing(live:true)
            _ = await js("document.querySelector('input').click(); 'done'")
            try? await Task.sleep(for:.milliseconds(200))
            precondition(model.draft == liveText.replacingOccurrences(of:"[ ]",with:"[x]"),model.draft)
            model.beginEditing()
            let raw = await js("document.querySelector('.cm-lineNumbers') ? document.querySelector('.cm-content').textContent : 'missing'")
            precondition(raw.contains("**粗体**") && raw.contains("[x]") && model.editor === liveEditor,raw)
            liveEditor.command(false)
            try? await Task.sleep(for:.milliseconds(200))
            precondition(model.draft == liveText && !model.dirty)
            model.beginEditing(live:true)
            liveEditor.command(true)
            let highlighted = await js("document.querySelector('.mt-block .hljs-keyword')?.textContent || 'missing'")
            precondition(highlighted=="let",highlighted)
            _ = await js("""
            (()=>{let field=document.querySelector('td input')
              field.focus()
              field.value='新一'
              field.dispatchEvent(new Event('input',{bubbles:true}))
              return 'ok'})()
            """)
            try? await Task.sleep(for:.milliseconds(200))
            precondition(model.draft.contains("|新一|二|") && model.draft.contains("- [x] 任务"),model.draft)
            let focus = await js("String(document.activeElement===document.querySelector('td input'))")
            precondition(focus=="true","Lost cell focus")
            _ = await js("document.querySelector('.mt-grid button').click(); 'ok'")
            let rowCount = await js("String(document.querySelectorAll('.mt-grid tr').length)")
            precondition(rowCount=="3",model.draft)
            _ = await js("document.querySelectorAll('.mt-grid button')[1].click(); 'ok'")
            let colCount = await js("String(document.querySelectorAll('.mt-grid th').length)")
            precondition(colCount=="3",model.draft)
            liveEditor.command(false)
            try? await Task.sleep(for:.milliseconds(150))
            liveEditor.command(false)
            try? await Task.sleep(for:.milliseconds(150))
            let afterGrid = model.draft
            _ = await js("""
            (()=>{let sel=document.querySelector('.mt-codebar select')
            sel.value='javascript'
            sel.dispatchEvent(new Event('change'))
            return 'ok'})()
            """)
            try? await Task.sleep(for:.milliseconds(150))
            precondition(model.draft.contains("```javascript"),model.draft)
            liveEditor.command(false)
            try? await Task.sleep(for:.milliseconds(150))
            precondition(model.draft == afterGrid)
            liveEditor.insertBlock("mermaid")
            var graph = ""
            for _ in 0..<35 {
                graph = await js("String(document.querySelector('.mt-diagram img')?.naturalWidth || document.querySelector('.mt-diagram')?.textContent)")
                if (Int(graph) ?? 0) > 0 { break }
            }
            precondition((Int(graph) ?? 0)>0,"Mermaid preview failed: \(graph) \(model.draft)")
            // Change an existing code block to Mermaid. Invalid syntax must not discard source.
            _ = await js("""
            (()=>{let sel=[...document.querySelectorAll('.mt-codebar select')].find(el=>el.value==='swift')
            sel.value='mermaid'
            sel.dispatchEvent(new Event('change'))
            return 'ok'})()
            """)
            var failure = ""
            for _ in 0..<20 {
                failure = await js("document.querySelector('.mt-error')?.textContent || ''")
                if !failure.isEmpty { break }
            }
            precondition(!failure.isEmpty && model.draft.contains("let x = 1"),failure)
            liveEditor.command(false)
            let restored = await js("String(!document.querySelector('.mt-error') && !!document.querySelector('.mt-diagram img'))")
            precondition(restored=="true",restored)
            liveEditor.command(false)
            try? await Task.sleep(for:.milliseconds(200))
            precondition(model.draft == afterGrid)
            let board = NSPasteboard.withUniqueName()
            let bitmap = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:4,pixelsHigh:4,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
            board.setData(bitmap.representation(using:.png,properties:[:])!,forType:.png)
            precondition(liveEditor.pasteImage(from:board))
            board.releaseGlobally()
            try? await Task.sleep(for:.milliseconds(250))
            let pictures = try! FileManager.default.contentsOfDirectory(atPath:dir.appendingPathComponent("assets").path)
            precondition(pictures.count==1 && model.draft.contains("![图片](assets/\(pictures[0]))"),model.draft)
            liveEditor.command(false)
            try? await Task.sleep(for:.milliseconds(200))
            precondition(model.draft == afterGrid)
            print("Grid, code languages, Mermaid preview and clipboard image passed")
            precondition(model.saveDocument() && model.finishEditing())
            let liveSaved = try! String(contentsOf:file,encoding:.utf8)
            precondition(liveSaved == liveText.replacingOccurrences(of:"[ ]",with:"[x]").replacingOccurrences(of:"|一",with:"|新一"))
            precondition(model.editor == nil && model.history.entries.last?.count == 1)
            print("Live mode passed: formatting, image, checkbox, source switch, undo/redo, table editing, save")
            model.beginEditing()
            for _ in 0..<60 {
                if model.editor?.ready == true { break }
                try? await Task.sleep(for:.milliseconds(100))
            }
            model.updateDraft("draft")
            try! FileManager.default.removeItem(at:file)
            model.diskChanged(file)
            precondition(model.conflict && model.draft == "draft" && model.dirty)
            model.stopEditing()
            print("Editor passed: edit, undo/redo, save, clean reload, BOM, mixed line endings, conflict, deletion")

            let htmlDoc = dir.appendingPathComponent("github-readme.md")
            try! """
            <div align="center">
              <img src="./test.svg" alt="Logo" width="48" height="48" onerror="window.__xss=1" />
              <h1>Web Tools</h1>
              <p><img src="https://img.shields.io/badge/Tools-17-2563eb?style=flat-square" alt="Tools Count" /></p>
              <p><a href="#tips">Tips</a> <a href="javascript:window.__xss=2">Bad</a></p>
            </div>
            <script>window.__xss=3</script>

            > [!TIP]
            > **安全渲染提示**
            """.write(to: htmlDoc, atomically: true, encoding: .utf8)
            model.open(htmlDoc)
            var htmlCheck = ""
            for _ in 0..<50 {
                try? await Task.sleep(for: .milliseconds(150))
                htmlCheck = (try? await web.evaluateJavaScript("""
                  [
                    document.querySelector('[data-align="center"] h1')?.textContent,
                    document.querySelector('img[width="48"]')?.naturalWidth,
                    document.querySelector('.mt-badge-k')?.textContent,
                    document.querySelector('.mt-badge-v')?.textContent,
                    Boolean(document.querySelector('.mt-alert-tip .mt-alert-title')),
                    typeof window.__xss,
                    Boolean(document.querySelector('article script')),
                    Boolean(document.querySelector('a[href^="javascript:"]'))
                  ].join('|')
                """) as? String) ?? ""
                if htmlCheck == "Web Tools|12|Tools|17|true|undefined|false|false" { break }
            }
            precondition(htmlCheck == "Web Tools|12|Tools|17|true|undefined|false|false", "HTML/Alert/Sanitizer check failed: \(htmlCheck)")
            precondition(model.history.entries.last?.title == "Web Tools", "HTML h1 title missing: \(model.history.entries.last?.title ?? "")")
            print("Safe HTML, offline badges, GitHub alerts, and XSS sanitization passed")

            // P0 + Multi-Window checks: outline, code copy button, in-page find, lightbox, shared HistoryStore & zoom
            let richDoc = dir.appendingPathComponent("p0-checks.md")
            try! """
            # P0 Overview

            ## Section One
            Alpha beta alpha gamma.

            ```swift
            let greeting = "hi"
            ```

            ![Sample](test.svg)

            ## Section Two
            Final alpha section.
            """.write(to: richDoc, atomically: true, encoding: .utf8)
            model.open(richDoc)
            for _ in 0..<50 {
                if model.outline.count == 3 { break }
                try? await Task.sleep(for: .milliseconds(120))
            }
            precondition(model.outline.map(\.text) == ["P0 Overview", "Section One", "Section Two"], "Outline mismatch: \(model.outline)")
            let hasCopyBtn = (try? await web.evaluateJavaScript("Boolean(document.querySelector('.mt-pre-wrap .mt-copy-btn'))") as? Bool) ?? false
            precondition(hasCopyBtn, "Missing reader code copy button")
            let findResult = (try? await web.evaluateJavaScript("(() => { const r1 = mtFind('alpha', 0); const r2 = mtFind('alpha', 1); const marks = document.querySelectorAll('mark.mt-find').length; mtClearFind(); const cleared = document.querySelectorAll('mark.mt-find').length; return [r1.total, r1.current, r2.current, marks, cleared].join('|'); })()") as? String) ?? ""
            precondition(findResult == "3|1|2|3|0", "Reader find failed: \(findResult)")
            let lightboxResult = (try? await web.evaluateJavaScript("(() => { document.querySelector('article img').click(); const open = Boolean(document.querySelector('.mt-lightbox img')); document.querySelector('.mt-lightbox').click(); const closed = !document.querySelector('.mt-lightbox'); return open + '|' + closed; })()") as? String) ?? ""
            precondition(lightboxResult == "true|true", "Lightbox failed: \(lightboxResult)")

            // Multi-window shared HistoryStore + zoom sync
            let secondModel = Model(store: model.store)
            secondModel.timer?.invalidate()
            let prevZoom = model.zoom
            model.zoomIn()
            precondition(abs(secondModel.zoom - model.zoom) < 0.001 && abs(secondModel.reader.web.pageZoom - model.zoom) < 0.001, "Zoom did not sync across windows")
            model.store.zoom = prevZoom
            let firstEntry = model.history.entries[0]
            model.pin(firstEntry)
            precondition(secondModel.history.entries[0].pinned == !firstEntry.pinned, "Shared HistoryStore pin did not sync")
            secondModel.cleanup()
            print("P0 reader features (outline, find, code copy, lightbox, zoom) and multi-window sync passed")

            try? FileManager.default.removeItem(at:dir)
            exit(passed && updated?.title == "Updated" && updated?.count == 1 ? 0 : 1)
        }
        app.run()
    }
}

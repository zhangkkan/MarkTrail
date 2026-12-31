import Foundation

@main struct HistoryTests {
    static func main() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:dir) }
        let file = dir.appendingPathComponent("history.json")
        var h = try History(file:file)
        let now = Date()
        for (days,index) in [(0,0),(1,1),(6,2),(7,3),(29,3),(30,4)] {
            h.visit("/tmp/Project/\(days).md",now:Calendar.current.date(byAdding:.day,value:-days,to:now)!)
            precondition(h.entries.last!.group(now) == index)
        }
        let first = h.entries[1].first
        h.visit(h.entries[1].path,now:now.addingTimeInterval(-1))
        h.entries[3].pinned = true
        h.entries[3].title = "设计说明"
        try h.save()
        let saved = try History(file:file)
        precondition(saved.entries.count == 6 && saved.entries[1].first == first)
        precondition(saved.sorted("设计",frequent:false).first!.pinned)
        precondition(saved.sorted("project",frequent:true)[1].count == 2)
        precondition(saved.sorted(".MD",frequent:false)[1].name == "0.md")
        let before = try Stamp(file)
        try h.save()
        let after = try Stamp(file)
        precondition(before != after)
        print("History tests passed")
    }
}

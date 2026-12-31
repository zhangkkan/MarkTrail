import Foundation

struct Entry: Codable, Identifiable, Equatable {
    let path: String
    var title = ""
    let first: Date
    var last: Date
    var count = 0
    var pinned = false
    var id: String { path }
    var url: URL { URL(fileURLWithPath: path) }
    var name: String { url.lastPathComponent }
    var folder: String { url.deletingLastPathComponent().lastPathComponent }
    func matches(_ query: String) -> Bool {
        query.isEmpty || path.localizedCaseInsensitiveContains(query) || title.localizedCaseInsensitiveContains(query)
    }
    func age(_ now: Date) -> Int {
        let cal = Calendar.current
        return cal.dateComponents([.day], from: cal.startOfDay(for: last), to: cal.startOfDay(for: now)).day ?? 0
    }
    func group(_ now: Date) -> Int {
        switch age(now) {
        case ...0: return 0
        case 1: return 1
        case 2..<7: return 2
        case 7..<30: return 3
        default: return 4
        }
    }
}

struct History: Equatable {
    var entries: [Entry] = []
    let file: URL
    init(file: URL) throws {
        self.file = file
        if FileManager.default.fileExists(atPath: file.path) {
            entries = try JSONDecoder().decode([Entry].self, from: Data(contentsOf: file))
        }
    }
    mutating func visit(_ path: String, now: Date = Date()) {
        if !entries.contains(where: { $0.path == path }) {
            entries.append(Entry(path: path, first: now, last: now))
        }
        if let i = entries.firstIndex(where: { $0.path == path }) {
            entries[i].count += 1
            entries[i].last = now
        }
    }
    func sorted(_ query: String, frequent: Bool) -> [Entry] {
        entries.filter { $0.matches(query) }.sorted {
            if $0.pinned != $1.pinned { return $0.pinned }
            if frequent && $0.count != $1.count { return $0.count > $1.count }
            return $0.last > $1.last
        }
    }
    func save() throws {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(entries).write(to: file, options: .atomic)
    }
}

struct Stamp: Equatable {
    let date: Date
    let size: UInt64
    let inode: UInt64
    init(_ url: URL) throws {
        let attrs = try FileManager.default.attributesOfItem(atPath: url.resolvingSymlinksInPath().path)
        date = attrs[.modificationDate] as? Date ?? .distantPast
        size = attrs[.size] as? UInt64 ?? 0
        inode = attrs[.systemFileNumber] as? UInt64 ?? 0
    }
}

import Foundation
import CryptoKit
import Darwin

struct SavePoint: Identifiable, Codable, Equatable, Sendable {
    let id: UUID
    let created: Date
    let beforeRestore: Bool
    let bytes: Int64
    let files: [String: Data]
}

enum SaveIssue: LocalizedError {
    case unsafe, busy, empty, changed, space, identical
    var errorDescription: String? {
        switch self {
        case .unsafe: "Choose a local save folder without links or special files."
        case .busy: "Close the game and finish shader preparation first."
        case .empty: "Play the game and save your progress before making a backup."
        case .changed: "Save files changed or failed verification. Your current progress is intact."
        case .space: "Free up space on the startup disk and try again."
        case .identical: "Your current saves already match this backup."
        }
    }
}

actor SaveArchive: Identifiable {
    private let live: URL
    private let storage: URL
    private let lock: URL
    private let fm = FileManager.default

    init(live: URL, home: URL = FileManager.default.homeDirectoryForCurrentUser) throws {
        let base = home.appendingPathComponent("Library/Application Support/ScarlettMac")
        let name = live.lastPathComponent
        guard name.range(of: "^[0-9a-f]{24}$", options: .regularExpression) != nil,
              live.path == base.appendingPathComponent("Saves/\(name)").path else { throw SaveIssue.unsafe }
        self.live = live
        storage = base.appendingPathComponent("Save Backups/\(name)")
        lock = home.appendingPathComponent("Library/Caches/ScarlettMac/direct-metal.lock")
    }

    private func checked(_ url: URL) throws {
        guard url.resolvingSymlinksInPath().path == url.path else { throw SaveIssue.unsafe }
    }

    private func directory(_ url: URL) throws {
        try checked(url)
        try fm.createDirectory(at: url, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        try checked(url)
    }

    private func exclusive<T>(_ action: () throws -> T) throws -> T {
        try directory(lock.deletingLastPathComponent())
        let fd = open(lock.path, O_RDWR | O_CREAT | O_NOFOLLOW | O_CLOEXEC, 0o600)
        guard fd >= 0 else { throw SaveIssue.unsafe }
        defer { close(fd) }
        guard flock(fd, LOCK_EX | LOCK_NB) == 0 else { throw SaveIssue.busy }
        try checked(live)
        try directory(storage)
        return try action()
    }

    private func inspect(_ root: URL, automatic: Bool = false) throws -> SavePoint {
        try checked(root)
        guard fm.fileExists(atPath: root.path) else { throw SaveIssue.empty }
        var files: [String: Data] = [:]
        var total: Int64 = 0
        func visit(_ folder: URL, prefix: String = "") throws {
            for file in try fm.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil) {
                let info = try fm.attributesOfItem(atPath: file.path)
                let key = prefix + file.lastPathComponent
                guard files[key] == nil else { throw SaveIssue.unsafe }
                switch info[.type] as? FileAttributeType {
                case .typeDirectory:
                    files[key] = Data()
                    try visit(file, prefix: key + "/")
                case .typeRegular:
                    guard (info[.referenceCount] as? NSNumber)?.intValue == 1 else { throw SaveIssue.unsafe }
                    let handle = try FileHandle(forReadingFrom: file)
                    defer { try? handle.close() }
                    var digest = SHA256()
                    while let chunk = try handle.read(upToCount: 131072), !chunk.isEmpty {
                        digest.update(data: chunk)
                        total += Int64(chunk.count)
                    }
                    files[key] = Data(digest.finalize())
                default: throw SaveIssue.unsafe
                }
            }
        }
        try visit(root)
        guard total > 0 else { throw SaveIssue.empty }
        return SavePoint(id: UUID(), created: Date(), beforeRestore: automatic, bytes: total, files: files)
    }

    private func location(_ id: UUID) -> URL { storage.appendingPathComponent(id.uuidString) }

    private func record(_ id: UUID) throws -> SavePoint {
        let path = location(id).appendingPathComponent("record.json")
        try checked(path)
        let attrs = try fm.attributesOfItem(atPath: path.path)
        guard attrs[.type] as? FileAttributeType == .typeRegular,
              let size = attrs[.size] as? NSNumber, size.intValue < 8 * 1024 * 1024 else { throw SaveIssue.unsafe }
        let point = try JSONDecoder().decode(SavePoint.self, from: Data(contentsOf: path))
        guard point.id == id, point.bytes > 0, !point.files.isEmpty else { throw SaveIssue.changed }
        return point
    }

    func list() throws -> [SavePoint] {
        try checked(storage)
        guard fm.fileExists(atPath: storage.path) else { return [] }
        return try fm.contentsOfDirectory(atPath: storage.path)
            .compactMap { UUID(uuidString: $0) }.compactMap { try? record($0) }.sorted { $0.created > $1.created }
    }

    func reveal(_ point: SavePoint) throws -> URL {
        guard try record(point.id) == point else { throw SaveIssue.changed }
        let files = location(point.id).appendingPathComponent("Files")
        try checked(files)
        return files
    }

    @discardableResult
    func save(restoring requested: SavePoint? = nil) throws -> SavePoint {
        try exclusive {
            let source = try requested.map { try reveal($0) } ?? live
            let existing = fm.fileExists(atPath: live.path)
            let empty = existing ? try fm.contentsOfDirectory(atPath: live.path).isEmpty : true
            let previous = empty ? nil : try inspect(live, automatic: requested != nil)
            guard let expected = requested ?? previous else { throw SaveIssue.empty }
            if requested != nil {
                let original = try inspect(source)
                guard original.files == expected.files, original.bytes == expected.bytes else { throw SaveIssue.changed }
                guard expected.files != previous?.files else { throw SaveIssue.identical }
            }
            let free = try storage.resourceValues(forKeys: [.volumeAvailableCapacityKey]).volumeAvailableCapacity ?? 0
            guard Int64(free) - 128 * 1024 * 1024 > expected.bytes else { throw SaveIssue.space }
            let dest = location(previous?.id ?? UUID())
            try fm.createDirectory(at: dest, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
            var complete = false
            defer { if !complete { try? fm.removeItem(at: dest) } }
            let staged = dest.appendingPathComponent("Files")
            try fm.copyItem(at: source, to: staged)
            let copy = try inspect(staged)
            guard copy.files == expected.files, copy.bytes == expected.bytes else { throw SaveIssue.changed }
            guard let previous else {
                try directory(live.deletingLastPathComponent())
                let flags = existing ? 0 : UInt32(RENAME_EXCL)
                guard renamex_np(staged.path, live.path, flags) == 0 else { throw SaveIssue.changed }
                return expected
            }
            guard try inspect(live).files == previous.files else { throw SaveIssue.changed }
            try JSONEncoder().encode(previous).write(to: dest.appendingPathComponent("record.json"), options: .atomic)
            guard try record(previous.id) == previous else { throw SaveIssue.changed }
            if requested != nil {
                guard renamex_np(staged.path, live.path, UInt32(RENAME_SWAP)) == 0 else {
                    throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
                }
            }
            complete = true
            return previous
        }
    }
}

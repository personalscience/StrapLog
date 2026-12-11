import Foundation
import GRDB

/// Single-file export of one recording for Files / AirDrop / the skills.
/// A fresh file gets the current schema (`Schema.migrator`), then only this recording's rows
/// are copied into it from the live database (`ATTACH`, one `INSERT … SELECT` per table), so
/// the cost follows the one recording, not every recording the phone holds. The old way,
/// `VACUUM INTO` of the whole live database, took 14–19 s on the phone by December 2026 and
/// blocked ingest while it ran (straplog-n7f.6). The copy uses rollback journaling, so readers
/// never create `-wal`/`-shm` sidecars. One recording per file means deleting a recording and
/// its file leaves no copy of it in iCloud Drive.
///
/// The partial file lives in a replacement directory on the destination's volume, outside
/// the destination folder, so iCloud Drive never uploads it; the swap is file-coordinated so
/// the iCloud daemon sees one complete write.
public enum Snapshot {
    /// The schema alias the copy is attached under, on the live writer's connection.
    private static let alias = "snapshot"
    /// Tables the fresh file already has whole: the migrator wrote them.
    private static let migratorOwned: Set<String> = ["grdb_migrations"]

    /// `meta` rows are added to the copy's `meta` table (`ExportMeta`), replacing equal keys.
    public static func write(_ database: StrapLogDatabase, recordingId: Int64, to url: URL,
                             meta: [String: String] = [:]) throws {
        let fm = FileManager.default
        try fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let scratch = try fm.url(for: .itemReplacementDirectory, in: .userDomainMask,
                                 appropriateFor: url, create: true)
        defer { try? fm.removeItem(at: scratch) }
        let tmp = scratch.appendingPathComponent(url.lastPathComponent)

        let copy = try DatabaseQueue(path: tmp.path)
        try Schema.migrator.migrate(copy)
        try copy.close()
        try database.writer.writeWithoutTransaction { db in
            try db.execute(sql: "ATTACH DATABASE ? AS \(alias)", arguments: [tmp.path])
            do {
                try db.inTransaction {
                    try copyRows(of: recordingId, db: db)
                    return .commit
                }
            } catch {
                try? db.execute(sql: "DETACH DATABASE \(alias)")
                throw error
            }
            try db.execute(sql: "DETACH DATABASE \(alias)")
        }
        let finished = try DatabaseQueue(path: tmp.path)
        try finished.writeWithoutTransaction { db in
            for (key, value) in meta {
                try db.execute(sql: "INSERT OR REPLACE INTO meta(key, value) VALUES (?, ?)", arguments: [key, value])
            }
            try db.execute(sql: "PRAGMA journal_mode = DELETE")
        }
        try finished.close()
        try CoordinatedFile.replace(url, with: tmp)
    }

    /// Every live table into the attached copy: `recording` by id, a table with a
    /// `recording_id` column by that, any other table whole (`meta`). Columns are named from
    /// the live table, so a table added later is exported without changes here.
    private static func copyRows(of recordingId: Int64, db: Database) throws {
        let tables = try String.fetchAll(db, sql: """
            SELECT name FROM main.sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'
            """)
        for table in tables where !migratorOwned.contains(table) {
            let columns = try db.columns(in: table, in: "main").map(\.name)
            let list = columns.map { $0.quotedDatabaseIdentifier }.joined(separator: ", ")
            let quoted = table.quotedDatabaseIdentifier
            let filter: String
            if table == "recording" {
                filter = "WHERE id = ?"
            } else if columns.contains("recording_id") {
                filter = "WHERE recording_id = ?"
            } else {
                filter = ""
            }
            try db.execute(sql: """
                INSERT OR REPLACE INTO \(alias).\(quoted)(\(list)) SELECT \(list) FROM main.\(quoted) \(filter)
                """, arguments: filter.isEmpty ? [] : [recordingId])
        }
    }

    /// `YYMMDD-HHMM-<name>.sqlite` in the recording's local time; name sanitised for file systems.
    public static func fileName(for recording: Recording) -> String {
        let local = Date(timeIntervalSince1970: Double(recording.startedAtMs) / 1000
                         + Double(recording.tzOffsetS))
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "UTC")
        f.dateFormat = "yyMMdd-HHmm"
        let stamp = f.string(from: local)
        let safe = String(recording.name.map { $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" ? $0 : "_" })
        return safe.isEmpty ? "\(stamp).sqlite" : "\(stamp)-\(safe).sqlite"
    }
}

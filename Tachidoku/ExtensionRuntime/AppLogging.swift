//
//  AppLogging.swift
//  Tachidoku
//
//  The app's own log: timestamped entries kept in memory and in a small file under the
//  app's folder, so Advanced > Display Logs and Export Logs show what the app and its
//  extensions did, and mirrored to OSLog for Console.
//

import Foundation
import OSLog

enum AppLogLevel: String, Codable, CaseIterable, Sendable {
    case debug = "DEBUG"
    case info = "INFO"
    case notice = "NOTICE"
    case warning = "WARN"
    case error = "ERROR"
    case fault = "FAULT"
}

enum AppLogCategory: String, Codable, CaseIterable, Sendable {
    case app = "App"
    case store = "Store"
    case sources = "Sources"
    case runtime = "ExtensionHost"
    case module = "ModuleRuntime"
    case script = "ScriptRuntime"
    case java = "JavaRuntime"
    case network = "Network"
    case web = "WebView"
    case cloudflare = "Cloudflare"
    case downloads = "Downloads"
    case images = "Images"
    case reader = "Reader"
    case tracker = "Tracker"
    case backup = "Backup"
    case extensions = "Extensions"
}

enum AppLog {
    /// Entries kept in memory for Display Logs and the log file.
    static let maxEntries = 4000
    /// The log file is trimmed back to this many bytes once it grows past `maxFileSize`.
    static let maxFileSize = 512 * 1024
    private static let keepOnTrim = 384 * 1024
    private static let maxMessageLength = 4000
    private static let subsystem = Bundle.main.bundleIdentifier ?? "app.Tachidoku"

    private final class State: @unchecked Sendable {
        let lock = NSLock()
        let queue = DispatchQueue(label: "Tachidoku.app-log", qos: .utility)
        let directory: URL
        let fileURL: URL
        var lines: [String] = []
        var pendingWrite = ""
        var writeScheduled = false
        var loaded = false
        var osLoggers: [String: Logger] = [:]
        let formatter: DateFormatter

        init() {
            let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? FileManager.default.temporaryDirectory
            directory = base
                .appendingPathComponent("Tachidoku", isDirectory: true)
                .appendingPathComponent("Logs", isDirectory: true)
            fileURL = directory.appendingPathComponent("app.log")
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"
            self.formatter = formatter
        }

        func loadIfNeededLocked() {
            guard !loaded else { return }
            loaded = true
            guard let data = try? Data(contentsOf: fileURL), !data.isEmpty else { return }
            var kept = data
            var skipFirstLine = false
            if data.count > AppLog.maxFileSize {
                kept = Data(data.suffix(AppLog.maxFileSize))
                skipFirstLine = true
            }
            var text = String(decoding: kept, as: UTF8.self)
            if skipFirstLine, let newline = text.firstIndex(of: "\n") {
                text = String(text[text.index(after: newline)...])
            }
            let entries = text.split(separator: "\n", omittingEmptySubsequences: true).map(String.init)
            lines = Array(entries.suffix(AppLog.maxEntries))
        }

        func appendToFile(_ text: String) {
            let manager = FileManager.default
            try? manager.createDirectory(at: directory, withIntermediateDirectories: true)
            let data = Data(text.utf8)
            guard let handle = try? FileHandle(forWritingTo: fileURL) else {
                try? data.write(to: fileURL, options: .atomic)
                return
            }
            do {
                let end = try handle.seekToEnd()
                try handle.write(contentsOf: data)
                try handle.close()
                if end + UInt64(data.count) > UInt64(AppLog.maxFileSize) { trimFile() }
            } catch {
                try? handle.close()
            }
        }

        private func trimFile() {
            guard let data = try? Data(contentsOf: fileURL), data.count > AppLog.keepOnTrim else { return }
            let kept = Data(data.suffix(AppLog.keepOnTrim))
            if let newline = kept.firstIndex(of: 0x0A), newline + 1 < kept.endIndex {
                let trimmed = kept[kept.index(after: newline)...]
                try? Data(trimmed).write(to: fileURL, options: .atomic)
            } else {
                try? kept.write(to: fileURL, options: .atomic)
            }
        }
    }

    private static let state = State()

    // MARK: - Logging

    static func debug(_ category: AppLogCategory, _ message: @autoclosure () -> String) {
        write(.debug, category.rawValue, message())
    }

    static func info(_ category: AppLogCategory, _ message: @autoclosure () -> String) {
        write(.info, category.rawValue, message())
    }

    static func notice(_ category: AppLogCategory, _ message: @autoclosure () -> String) {
        write(.notice, category.rawValue, message())
    }

    static func warning(_ category: AppLogCategory, _ message: @autoclosure () -> String) {
        write(.warning, category.rawValue, message())
    }

    static func error(_ category: AppLogCategory, _ message: @autoclosure () -> String) {
        write(.error, category.rawValue, message())
    }

    static func fault(_ category: AppLogCategory, _ message: @autoclosure () -> String) {
        write(.fault, category.rawValue, message())
    }

    static func log(_ level: AppLogLevel, _ category: AppLogCategory, _ message: String) {
        write(level, category.rawValue, message)
    }

    private static func write(_ level: AppLogLevel, _ category: String, _ raw: String) {
        let message = cleaned(raw)
        record(level, category, message)
        mirror(level, category, message)
    }

    private static func cleaned(_ raw: String) -> String {
        var text = raw.replacingOccurrences(of: "\r\n", with: "\n")
        if text.contains("0x") { text = AppLogMessage.withoutAddresses(text) }
        if text.count > maxMessageLength {
            text = String(text.prefix(maxMessageLength)) + "… (\(text.count) characters)"
        }
        return text
    }

    private static func record(_ level: AppLogLevel, _ category: String, _ message: String) {
        let state = state
        state.lock.lock()
        state.loadIfNeededLocked()
        let stamp = state.formatter.string(from: Date())
        let indented = message.replacingOccurrences(of: "\n", with: "\n    ")
        let line = "\(stamp) [\(level.rawValue)] [\(category)] \(indented)"
        state.lines.append(line)
        if state.lines.count > maxEntries {
            state.lines.removeFirst(state.lines.count - maxEntries)
        }
        state.pendingWrite += line + "\n"
        let shouldSchedule = !state.writeScheduled
        if shouldSchedule { state.writeScheduled = true }
        state.lock.unlock()
        if shouldSchedule {
            state.queue.async { flushWrites() }
        }
    }

    private static func mirror(_ level: AppLogLevel, _ category: String, _ message: String) {
        let state = state
        state.lock.lock()
        let logger: Logger
        if let cached = state.osLoggers[category] {
            logger = cached
        } else {
            let made = Logger(subsystem: subsystem, category: category)
            state.osLoggers[category] = made
            logger = made
        }
        state.lock.unlock()
        switch level {
        case .debug: logger.debug("\(message, privacy: .public)")
        case .info: logger.info("\(message, privacy: .public)")
        case .notice: logger.notice("\(message, privacy: .public)")
        case .warning: logger.warning("\(message, privacy: .public)")
        case .error: logger.error("\(message, privacy: .public)")
        case .fault: logger.fault("\(message, privacy: .public)")
        }
    }

    // MARK: - Reading the log

    /// Every kept entry, oldest first, for Display Logs and Export Logs.
    static func exportText() -> String {
        let state = state
        state.lock.lock()
        state.loadIfNeededLocked()
        let text = state.lines.joined(separator: "\n")
        state.lock.unlock()
        return text
    }

    static func clear() {
        let state = state
        state.lock.lock()
        state.loaded = true
        state.lines.removeAll()
        state.pendingWrite = ""
        state.lock.unlock()
        state.queue.async {
            try? FileManager.default.removeItem(at: state.fileURL)
        }
    }

    /// Waits for log lines still being written, as the app is about to be put away.
    static func flush() {
        state.queue.sync {}
    }

    // MARK: - Helpers for log messages

    /// A one-line summary of host call parameters, with values that could hold secrets hidden.
    static func summary(_ params: [String: String]) -> String {
        guard !params.isEmpty else { return "" }
        let hiddenKeys = ["cookie", "authorization", "token", "secret", "password", "body", "header", "key"]
        return params.keys.sorted().map { key in
            let lower = key.lowercased()
            if hiddenKeys.contains(where: { lower.contains($0) }) { return "\(key)=<hidden>" }
            let value = (params[key] ?? "").replacingOccurrences(of: "\n", with: " ")
            let short = value.count > 300 ? String(value.prefix(300)) + "…" : value
            return "\(key)=\(short)"
        }.joined(separator: " ")
    }

    static func elapsed(since start: Date) -> String {
        String(format: "%.0f ms", max(Date().timeIntervalSince(start) * 1000, 0))
    }

    static func level(javaName name: String) -> AppLogLevel {
        switch name.uppercased() {
        case "SEVERE", "ERROR", "ASSERT": return .error
        case "WARNING", "WARN": return .warning
        case "INFO": return .info
        case "CONFIG": return .notice
        default: return .debug
        }
    }

    private static func flushWrites() {
        let state = state
        while true {
            state.lock.lock()
            guard !state.pendingWrite.isEmpty else {
                state.writeScheduled = false
                state.lock.unlock()
                return
            }
            let text = state.pendingWrite
            state.pendingWrite = ""
            state.lock.unlock()
            state.appendToFile(text)
        }
    }
}

enum AppLogMessage {
    private static let addressPattern = try? NSRegularExpression(pattern: "0x[0-9a-fA-F]+")

    /// The text with memory addresses (0x1a2b...) taken out, so the same fault reads alike.
    static func withoutAddresses(_ text: String) -> String {
        guard text.contains("0x"), let regex = addressPattern else { return text }
        let range = NSRange(text.startIndex..., in: text)
        return regex.stringByReplacingMatches(in: text, range: range, withTemplate: "")
    }
}

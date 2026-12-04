import AppKit
import Darwin
import Foundation

/// Shared last-good widget card frames for the host app and WidgetKit extension.
/// Host writes into Application Support; the sandboxed widget reads that folder via a
/// home-relative temporary exception, and also keeps its own durable local copy.
enum WidgetFrameCache {
    static let folderName = "widget-card-cache"

    private static var memory: [String: Data] = [:]
    private static let queue = DispatchQueue(label: "com.lingxi.widget-frame-cache")

    static func clampDimension(_ value: Double, fallback: Double = 360) -> Int {
        Int(min(max(value.isFinite ? value : fallback, 160), 900))
    }

    static func safeFileName(for key: String) -> String {
        key
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: ":", with: "_")
            .replacingOccurrences(of: "?", with: "_")
            .replacingOccurrences(of: "&", with: "_")
            .replacingOccurrences(of: "=", with: "_")
            + ".png"
    }

    static func cardKey(kind: String, id: String?, width: Int, height: Int, dark: Bool) -> String {
        let scheme = dark ? "dark" : "light"
        switch kind {
        case "printer":
            return "printer-\(id ?? "default")-\(width)x\(height)-\(scheme)"
        case "cloudflare":
            return "cloudflare-\(width)x\(height)-\(scheme)"
        case "home-assistant":
            return "home-assistant-\(id ?? "home-assistant")-\(width)x\(height)-\(scheme)"
        default:
            return "\(kind)-\(id ?? "default")-\(width)x\(height)-\(scheme)"
        }
    }

    /// Parse `/widget/image/...` request paths used by the desktop widget extension.
    static func cardKey(fromWidgetPath fullPath: String) -> String? {
        let parts = fullPath.split(separator: "?", maxSplits: 1).map(String.init)
        guard let path = parts.first else { return nil }
        let kind: String
        if path.contains("/printer") {
            kind = "printer"
        } else if path.contains("/cloudflare") {
            kind = "cloudflare"
        } else if path.contains("/home-assistant") {
            kind = "home-assistant"
        } else {
            return nil
        }
        var items: [String: String] = [:]
        if parts.count > 1 {
            for piece in parts[1].split(separator: "&") {
                let kv = piece.split(separator: "=", maxSplits: 1).map(String.init)
                guard kv.count == 2 else { continue }
                items[kv[0]] = kv[1].removingPercentEncoding ?? kv[1]
            }
        }
        let width = clampDimension(Double(items["w"] ?? "") ?? 360)
        let height = clampDimension(Double(items["h"] ?? "") ?? 360)
        let dark = items["scheme"] == "dark"
        return cardKey(kind: kind, id: items["id"], width: width, height: height, dark: dark)
    }

    /// Real user home, not the sandboxed container home.
    /// WidgetKit extensions resolve FileManager.homeDirectoryForCurrentUser inside
    /// their container, so host Application Support would be missed without this.
    private static var realUserHome: URL {
        if let pw = getpwuid(getuid()), let dir = pw.pointee.pw_dir {
            return URL(fileURLWithPath: String(cString: dir), isDirectory: true)
        }
        if let home = ProcessInfo.processInfo.environment["HOME"], !home.isEmpty,
           !home.contains("/Containers/") {
            return URL(fileURLWithPath: home, isDirectory: true)
        }
        return FileManager.default.homeDirectoryForCurrentUser
    }

    private static var isWidgetExtension: Bool {
        (Bundle.main.bundleIdentifier ?? "").contains("widgets")
    }

    private static var hostSupportDirectories: [URL] {
        // Always address the real user home. The widget entitlement
        // temporary-exception.files.home-relative-read-only allows these reads.
        return ["LinxDisplayBeta2", "LinxDisplay"].map {
            realUserHome
                .appendingPathComponent("Library/Application Support/\($0)", isDirectory: true)
                .appendingPathComponent(folderName, isDirectory: true)
        }
    }

    private static var localDurableDirectory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent("LingxiWidgetFrames", isDirectory: true)
    }

    private static var localCacheDirectory: URL {
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent("LingxiWidgetImages", isDirectory: true)
    }

    private static var readDirectories: [URL] {
        // Host frames first (shared truth), then widget-local copies.
        hostSupportDirectories + [localDurableDirectory, localCacheDirectory]
    }

    private static var writeDirectories: [URL] {
        if isWidgetExtension {
            // Widget can only reliably write inside its container.
            return [localDurableDirectory, localCacheDirectory]
        }
        return hostSupportDirectories + [localDurableDirectory, localCacheDirectory]
    }

    private static func ensureDir(_ url: URL) {
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    static func isUsable(_ data: Data?) -> Bool {
        guard let data, data.count >= 800 else { return false }
        guard data.starts(with: [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]) else { return false }
        guard let image = NSImage(data: data), image.size.width >= 8, image.size.height >= 8 else { return false }
        guard let tiff = image.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff),
              let pixels = rep.bitmapData else { return true }
        let width = rep.pixelsWide
        let height = rep.pixelsHigh
        let spp = rep.samplesPerPixel
        guard width > 0, height > 0, spp >= 3 else { return true }
        var samples = 0
        var nearPaper = 0
        var nearInk = 0
        let stepX = max(1, width / 24)
        let stepY = max(1, height / 24)
        let rowBytes = rep.bytesPerRow
        for y in stride(from: 0, to: height, by: stepY) {
            let row = pixels.advanced(by: y * rowBytes)
            for x in stride(from: 0, to: width, by: stepX) {
                let px = row.advanced(by: x * spp)
                let r = Int(px[0]), g = Int(px[1]), b = Int(px[2])
                let a = spp >= 4 ? Int(px[3]) : 255
                if a < 16 { continue }
                samples += 1
                let bright = (r + g + b) / 3
                if r >= 245 && g >= 245 && b >= 245 { nearPaper += 1 }
                else if bright <= 48 { nearInk += 1 }
            }
        }
        guard samples > 0 else { return false }
        if Double(nearPaper) / Double(samples) > 0.985 { return false }
        if Double(nearInk) / Double(samples) > 0.985 { return false }
        return true
    }

    static func loadExact(key: String) -> Data? {
        if let data = queue.sync(execute: { memory[key] }), isUsable(data) { return data }
        let name = safeFileName(for: key)
        for dir in readDirectories {
            let url = dir.appendingPathComponent(name)
            guard let data = try? Data(contentsOf: url), isUsable(data) else { continue }
            queue.sync { memory[key] = data }
            // Promote host frames into the widget-local durable store when readable.
            ensureDir(localDurableDirectory)
            try? data.write(to: localDurableDirectory.appendingPathComponent(name), options: .atomic)
            return data
        }
        return nil
    }

    /// Prefer exact key, then same identity other sizes/schemes, then newest kind match.
    static func load(key: String) -> Data? {
        if let exact = loadExact(key: key) { return exact }
        let parts = key.split(separator: "-")
        guard parts.count >= 3 else { return newest(prefix: String(parts.first ?? Substring(key))) }
        let kind = String(parts[0])
        guard let scheme = parts.last, scheme == "dark" || scheme == "light" else {
            return newest(prefix: kind)
        }
        let sizePart = parts.count >= 2 ? String(parts[parts.count - 2]) : ""
        let idParts = parts.dropFirst().dropLast(2)
        let id = idParts.isEmpty ? nil : idParts.joined(separator: "-")

        let sizes = ["160x160", "300x150", "320x320", "160x150", "300x160", "320x160", sizePart]
        let schemes = [String(scheme), scheme == "dark" ? "light" : "dark"]
        var tried = Set<String>([key])
        for s in sizes where !s.isEmpty {
            for sc in schemes {
                let candidate: String
                if kind == "cloudflare" {
                    candidate = "cloudflare-\(s)-\(sc)"
                } else if let id {
                    candidate = "\(kind)-\(id)-\(s)-\(sc)"
                } else {
                    candidate = "\(kind)-\(s)-\(sc)"
                }
                if tried.insert(candidate).inserted, let data = loadExact(key: candidate) {
                    return data
                }
            }
        }
        if let id {
            return newest(prefix: "\(kind)-\(id)-") ?? newest(prefix: "\(kind)-")
        }
        return newest(prefix: "\(kind)-")
    }

    private static func newest(prefix: String) -> Data? {
        var newestURL: URL?
        var newestDate = Date.distantPast
        let needle = prefix
        for dir in readDirectories {
            guard let files = try? FileManager.default.contentsOfDirectory(
                at: dir,
                includingPropertiesForKeys: [.contentModificationDateKey],
                options: [.skipsHiddenFiles]
            ) else { continue }
            for url in files where url.pathExtension.lowercased() == "png" {
                let name = url.deletingPathExtension().lastPathComponent
                guard name.hasPrefix(needle) else { continue }
                let date = (try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
                if date > newestDate {
                    newestDate = date
                    newestURL = url
                }
            }
        }
        guard let newestURL, let data = try? Data(contentsOf: newestURL), isUsable(data) else { return nil }
        return data
    }

    static func save(_ data: Data, key: String) {
        guard isUsable(data) else { return }
        queue.sync { memory[key] = data }
        let name = safeFileName(for: key)
        for dir in writeDirectories {
            ensureDir(dir)
            try? data.write(to: dir.appendingPathComponent(name), options: .atomic)
        }
    }

    static func resolve(fresh: Data?, key: String) -> Data? {
        if let fresh, isUsable(fresh) {
            save(fresh, key: key)
            return fresh
        }
        return load(key: key)
    }
}

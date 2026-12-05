import Darwin
import Foundation

public enum StartupError: Error, LocalizedError {
    case writeFailed(String)
    case removeFailed(String)
    case appBundleMissing

    public var errorDescription: String? {
        switch self {
        case .writeFailed(let message): return "写入登录启动项失败：\(message)"
        case .removeFailed(let message): return "移除登录启动项失败：\(message)"
        case .appBundleMissing: return "找不到可登录启动的应用包，请从「应用程序」安装后再开启"
        }
    }
}

/// Login-item style LaunchAgent: start the menu-bar app at login without
/// activating the main settings window (`open -g` + `--launch-at-login`).
public final class StartupManager {
    /// Historical label from older builds; removed when enabling the current agent.
    public static let legacyLabel = "com.linxdisplay.macos"
    public static let label = "com.lingxi.multiscreen.beta2.login"
    public static let launchArgument = "--launch-at-login"

    public init() {}

    public var agentURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents/\(Self.label).plist")
    }

    public var legacyAgentURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents/\(Self.legacyLabel).plist")
    }

    /// Prefer the installed `.app` bundle so LaunchAgent can call `/usr/bin/open -g -a`.
    public var applicationBundlePath: String? {
        let bundle = Bundle.main.bundleURL
        if bundle.pathExtension == "app" {
            return bundle.path
        }
        // SPM / nested executable: walk up to the nearest .app
        var url = bundle
        for _ in 0..<6 {
            if url.pathExtension == "app" { return url.path }
            url.deleteLastPathComponent()
        }
        let candidates = [
            "/Applications/多屏灵犀.app",
            "/Applications/多屏灵犀 2.0 测试版.app",
        ]
        for path in candidates where FileManager.default.fileExists(atPath: path) {
            return path
        }
        return nil
    }

    public func isEnabled() -> Bool {
        FileManager.default.fileExists(atPath: agentURL.path)
            || FileManager.default.fileExists(atPath: legacyAgentURL.path)
    }

    public func setEnabled(_ enabled: Bool) throws {
        if enabled {
            guard let appPath = applicationBundlePath else {
                throw StartupError.appBundleMissing
            }
            try removeAgent(at: legacyAgentURL, label: Self.legacyLabel)
            let plist: [String: Any] = [
                "Label": Self.label,
                // -g: open without bringing the app to the foreground.
                "ProgramArguments": [
                    "/usr/bin/open", "-g", "-a", appPath,
                    "--args", Self.launchArgument
                ],
                "RunAtLoad": true,
                "LimitLoadToSessionType": "Aqua"
            ]
            do {
                try FileManager.default.createDirectory(
                    at: agentURL.deletingLastPathComponent(), withIntermediateDirectories: true)
                let data = try PropertyListSerialization.data(
                    fromPropertyList: plist, format: .xml, options: 0)
                try data.write(to: agentURL, options: .atomic)
                reloadAgent(label: Self.label, plistURL: agentURL)
            } catch let error as StartupError {
                throw error
            } catch {
                throw StartupError.writeFailed(error.localizedDescription)
            }
        } else {
            try removeAgent(at: agentURL, label: Self.label)
            try removeAgent(at: legacyAgentURL, label: Self.legacyLabel)
        }
    }

    private func removeAgent(at url: URL, label: String) throws {
        bootout(label: label)
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        do {
            try FileManager.default.removeItem(at: url)
        } catch {
            throw StartupError.removeFailed(error.localizedDescription)
        }
    }

    private func reloadAgent(label: String, plistURL: URL) {
        bootout(label: label)
        let uid = getuid()
        _ = runLaunchctl(["bootstrap", "gui/\(uid)", plistURL.path])
    }

    private func bootout(label: String) {
        let uid = getuid()
        _ = runLaunchctl(["bootout", "gui/\(uid)/\(label)"])
    }

    @discardableResult
    private func runLaunchctl(_ arguments: [String]) -> Int32 {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/launchctl")
        process.arguments = arguments
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
            process.waitUntilExit()
            return process.terminationStatus
        } catch {
            return -1
        }
    }
}

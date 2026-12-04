import AppKit
import Foundation
import Network

/// 给 WidgetKit 扩展提供只读卡片快照。只监听本机，不暴露局域网。
final class WidgetBridgeServer {
    static let port: UInt16 = 8788
    private var listener: NWListener?
    private let queue = DispatchQueue(label: "com.lingxi.widget-bridge")
    private weak var model: AppModel?

    func start(model: AppModel) {
        guard listener == nil else { return }
        self.model = model
        do {
            let listener = try NWListener(using: .tcp, on: NWEndpoint.Port(rawValue: Self.port)!)
            self.listener = listener
            listener.newConnectionHandler = { [weak self] connection in
                self?.handle(connection)
            }
            listener.start(queue: queue)
        } catch {
            NSLog("[LinxDisplay] Widget bridge failed: \(error)")
        }
    }

    private func handle(_ connection: NWConnection) {
        connection.start(queue: queue)
        connection.receive(minimumIncompleteLength: 1, maximumLength: 16_384) { [weak self] data, _, _, _ in
            guard let self, let data,
                  let request = String(data: data, encoding: .utf8),
                  let line = request.components(separatedBy: "\r\n").first else {
                connection.cancel(); return
            }
            let parts = line.split(separator: " ")
            let fullPath = parts.count >= 2 ? String(parts[1]) : "/"
            let path = fullPath.split(separator: "?").first.map(String.init) ?? "/"

            // Fast path: answer image widgets from shared disk without waiting on
            // MainActor/ImageRenderer. Fresh frames are written whenever the host
            // is active and warms caches; this keeps desktop cards filled while
            // other apps are focused.
            if path.hasPrefix("/widget/image/"),
               let cached = AppModel.cachedWidgetCardImageForBridge(path: fullPath),
               WidgetFrameCache.isUsable(cached) {
                self.reply(connection, body: cached, contentType: "image/png")
                // Best-effort refresh for the next hit while the app is active.
                Task { @MainActor [weak self] in
                    guard let model = self?.model, NSApp.isActive else { return }
                    _ = model.widgetCardImage(path: fullPath)
                }
                return
            }

            Task { @MainActor [weak self] in
                guard let self, let model = self.model else { connection.cancel(); return }
                let body: Data
                let contentType: String
                if path == "/widget/cloudflare-map" {
                    body = model.widgetCloudflareMapPNG(path: fullPath) ?? Data()
                    contentType = body.isEmpty ? "application/json" : "image/png"
                } else if path == "/widget/printer-image" {
                    body = model.widgetPrinterImagePNG(path: fullPath) ?? Data()
                    contentType = body.isEmpty ? "application/json" : "image/png"
                } else if path.hasPrefix("/widget/image/") {
                    body = model.widgetCardImage(path: fullPath)
                        ?? AppModel.cachedWidgetCardImageForBridge(path: fullPath)
                        ?? Data()
                    contentType = body.isEmpty ? "application/json" : "image/png"
                } else if path == "/widget/printers" {
                    body = model.widgetPrinterListJSON()
                    contentType = "application/json; charset=utf-8"
                } else {
                    body = model.widgetSnapshotJSON(path: path)
                    contentType = "application/json; charset=utf-8"
                }
                self.reply(connection, body: body, contentType: contentType)
            }
        }
    }

    private func reply(_ connection: NWConnection, body: Data, contentType: String) {
        let header = "HTTP/1.1 200 OK\r\nContent-Type: \(contentType)\r\nContent-Length: \(body.count)\r\nConnection: close\r\n\r\n"
        var output = Data(header.utf8)
        output.append(body)
        connection.send(content: output, completion: .contentProcessed { _ in connection.cancel() })
    }
}

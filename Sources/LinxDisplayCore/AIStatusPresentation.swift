import Foundation

/// 中控、屏幕渲染与桌面小组件共用的 AI Agent 展示模型。
public struct AIStatusPresentation: Equatable, Sendable {
    public struct Row: Identifiable, Equatable, Sendable {
        public var id: String { entry.source }
        public let entry: AIStatusEntry
        public let progress: Double?
        public let primary: String
        public let secondary: String
        public let detail: String
        public let accent: String

        public init(entry: AIStatusEntry) {
            self.entry = entry
            let explicit = entry.progress.map { min(max($0, 0), 1) }
            switch entry.state {
            case .running: self.progress = explicit ?? 0.55
            case .approval: self.progress = explicit ?? 0.35
            case .completed: self.progress = explicit ?? 1
            case .error, .idle: self.progress = explicit
            }
            self.primary = entry.state.title
            self.secondary = entry.source
            let task = entry.task.trimmingCharacters(in: .whitespacesAndNewlines)
            let message = entry.message.trimmingCharacters(in: .whitespacesAndNewlines)
            let model = entry.model?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let detailParts = [task.isEmpty ? nil : task,
                               entry.detail?.trimmingCharacters(in: .whitespacesAndNewlines),
                               model.isEmpty ? nil : model,
                               message.isEmpty || message == task ? nil : message].compactMap { $0 }
            self.detail = detailParts.isEmpty ? "暂无任务详情" : detailParts.joined(separator: " · ")
            switch entry.state {
            case .running: self.accent = "green"
            case .approval: self.accent = "orange"
            case .error: self.accent = "red"
            case .completed: self.accent = "blue"
            case .idle: self.accent = "gray"
            }
        }
    }

    public let rows: [Row]
    public let primary: Row?
    public let activeCount: Int
    public let summary: String

    public init(entries: [AIStatusEntry]) {
        func rank(_ state: AIStatusState) -> Int {
            switch state {
            case .running: return 0
            case .approval: return 1
            case .error: return 2
            case .completed: return 3
            case .idle: return 4
            }
        }
        let sorted = entries.sorted {
            rank($0.state) == rank($1.state) ? $0.updatedAt > $1.updatedAt
                : rank($0.state) < rank($1.state)
        }
        let rows = sorted.map(Row.init)
        self.rows = rows
        self.primary = rows.first
        self.activeCount = entries.filter { $0.state == .running || $0.state == .approval }.count
        if entries.isEmpty {
            self.summary = "暂无状态"
        } else if activeCount > 0 {
            self.summary = "\(activeCount) 个活动状态"
        } else if let primary {
            self.summary = "\(primary.entry.source) · \(primary.entry.state.title)"
        } else {
            self.summary = "暂无状态"
        }
    }

    public static let empty = AIStatusPresentation(entries: [])

    /// 屏幕卡片用的一行标题。
    public var screenTitle: String {
        guard let primary else { return "AI 待命" }
        return primary.entry.task.isEmpty ? "\(primary.entry.source) · \(primary.entry.state.title)"
            : primary.entry.task
    }

    public var screenSubtitle: String {
        guard let primary else { return "Codex 自动检测 · 本机 hook 可上报" }
        var parts: [String] = [primary.entry.source, primary.entry.state.title]
        if let model = primary.entry.model, !model.isEmpty { parts.append(model) }
        if let quota = primary.entry.quotaHint, !quota.isEmpty { parts.append(quota) }
        return parts.joined(separator: " · ")
    }
}

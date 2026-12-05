import AppKit
import SwiftUI
import LinxDisplayCore

struct ControlCenterAIStatusCard: View {
    @ObservedObject var model: AppModel
    let height: CGFloat
    @State private var hovering = false

    var body: some View {
        GeometryReader { geometry in
            let presentation = AIStatusPresentation(entries: model.aiStatusEntries)
            let size = geometry.size
            let wide = size.width > size.height * 1.32
            let large = size.width >= 560 && size.height >= 540
            let tall = size.height > size.width * 1.30
            Group {
                if wide {
                    wideLayout(presentation, size: size)
                } else if large {
                    largeLayout(presentation, size: size)
                } else if tall {
                    tallLayout(presentation, size: size)
                } else {
                    compactLayout(presentation, size: size)
                }
            }
            .padding(padding(for: size, wide: wide, large: large))
            .frame(width: size.width, height: size.height, alignment: .topLeading)
            .controlCenterGlassCard(hovering: hovering)
        }
        .frame(height: height)
        .onHover { hovering = $0 }
        .contextMenu {
            Button("复制钩子说明") {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(
                    """
                    POST http://127.0.0.1:8765/ai-status
                    Content-Type: application/json

                    {"source":"Cursor","state":"running","task":"…","message":"…","progress":0.4,"model":"…","detail":"…","quotaHint":"…"}
                    规范来源：Codex / Cursor / Qwen / Grok / DeepSeek
                    state：idle | running | approval | error | completed
                    """,
                    forType: .string)
            }
        }
        .accessibilityIdentifier("control-center-source-ai-status")
    }

    private func padding(for size: CGSize, wide: Bool, large: Bool) -> CGFloat {
        if large { return 22 }
        if wide { return 16 }
        return size.width < 360 ? 14 : 18
    }

    private func header(_ presentation: AIStatusPresentation) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "sparkles").foregroundStyle(Color.accentColor)
            Text("AI 状态").font(.headline)
            Spacer()
            Text(presentation.summary)
                .font(.caption).foregroundStyle(.secondary).lineLimit(1)
        }
    }

    private func compactLayout(_ presentation: AIStatusPresentation, size: CGSize) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            header(presentation)
            Spacer(minLength: 0)
            if let primary = presentation.primary {
                hero(primary)
                if let progress = primary.progress {
                    ProgressView(value: progress).tint(color(primary.entry.state))
                }
                Text(primary.detail).font(.caption).foregroundStyle(.secondary).lineLimit(2)
            } else {
                emptyState(compact: true)
            }
            Spacer(minLength: 0)
            footer
        }
    }

    private func tallLayout(_ presentation: AIStatusPresentation, size: CGSize) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            header(presentation)
            if let primary = presentation.primary {
                hero(primary)
                if let progress = primary.progress {
                    ProgressView(value: progress).tint(color(primary.entry.state))
                }
            } else {
                emptyState(compact: false)
            }
            ScrollView {
                VStack(spacing: 8) {
                    ForEach(Array(presentation.rows.prefix(6))) { row in
                        rowView(row, compact: false)
                    }
                }
            }
            footer
        }
    }

    private func wideLayout(_ presentation: AIStatusPresentation, size: CGSize) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            header(presentation)
            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    if let primary = presentation.primary {
                        hero(primary)
                        if let progress = primary.progress {
                            ProgressView(value: progress).tint(color(primary.entry.state))
                        }
                        Text(primary.detail).font(.caption).foregroundStyle(.secondary).lineLimit(3)
                    } else {
                        emptyState(compact: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                VStack(spacing: 8) {
                    ForEach(Array(presentation.rows.prefix(4))) { row in
                        rowView(row, compact: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            Spacer(minLength: 0)
            footer
        }
    }

    private func largeLayout(_ presentation: AIStatusPresentation, size: CGSize) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            header(presentation)
            if let primary = presentation.primary {
                hero(primary)
                if let progress = primary.progress {
                    ProgressView(value: progress).tint(color(primary.entry.state))
                }
                Text(primary.detail).font(.subheadline).foregroundStyle(.secondary).lineLimit(3)
            } else {
                emptyState(compact: false)
            }
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(presentation.rows) { row in
                        rowView(row, compact: false)
                    }
                }
            }
            footer
        }
    }

    private func hero(_ row: AIStatusPresentation.Row) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(row.primary)
                .font(.system(size: 28, weight: .semibold, design: .rounded))
                .foregroundStyle(color(row.entry.state))
                .lineLimit(1)
            Text(row.secondary).font(.caption.weight(.medium)).foregroundStyle(.secondary)
        }
    }

    private func rowView(_ row: AIStatusPresentation.Row, compact: Bool) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: row.entry.state.symbol)
                .foregroundStyle(color(row.entry.state))
                .font(compact ? .system(size: 14) : .title3)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(row.entry.source).font(.subheadline.weight(.semibold))
                    Text(row.entry.state.title).font(.caption.weight(.medium)).foregroundStyle(color(row.entry.state))
                    Spacer(minLength: 0)
                    Text(row.entry.updatedAt, style: .time).font(.system(size: 9)).foregroundStyle(.tertiary)
                }
                Text(row.detail).font(.caption).foregroundStyle(.secondary).lineLimit(compact ? 1 : 2)
                if let progress = row.progress, !compact {
                    ProgressView(value: progress).tint(color(row.entry.state))
                }
            }
        }
        .padding(9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func emptyState(compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("暂无 AI 状态").font(.subheadline.weight(.semibold))
            Text(compact
                 ? "Codex 自动检测；Cursor / 千问 / Grok / DeepSeek 可由 hook 上报。"
                 : "Codex 会自动读取本机任务状态。Cursor、千问、Grok、DeepSeek 等可通过 POST 127.0.0.1:8765/ai-status 上报运行中任务与进度。")
                .font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var footer: some View {
        Text("hook: POST 127.0.0.1:8765/ai-status")
            .font(.system(size: 9)).foregroundStyle(.tertiary).lineLimit(1)
    }

    private func color(_ state: AIStatusState) -> Color {
        switch state {
        case .running: return .green
        case .approval: return .orange
        case .error: return .red
        case .completed: return .blue
        case .idle: return .gray
        }
    }
}

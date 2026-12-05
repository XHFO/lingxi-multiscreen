import Foundation
import LinxDisplayCore

/// AI Agent 状态 JSON 解析、展示模型与 Codex 行解析回归。
func testAIStatus() throws {
    let now = Date(timeIntervalSince1970: 1_767_000_000)

    // 1) Hook JSON：基础字段 + progress / model / detail。
    let json: [String: Any] = [
        "source": "Cursor",
        "state": "running",
        "task": "实现 AI 状态同步",
        "message": "正在编辑文件",
        "progress": 0.42,
        "model": "composer",
        "detail": "Write ReadPicoFirmwareView",
        "quotaHint": "Codex 98%"
    ]
    let entry = AIStatusEntry(json: json, now: now)
    check(entry != nil, "hook JSON 可解析")
    checkEqual(entry?.source, "Cursor", "来源名")
    checkEqual(entry?.state, .running, "运行状态")
    checkEqual(entry?.task, "实现 AI 状态同步", "任务名")
    check(abs((entry?.progress ?? -1) - 0.42) < 0.0001, "进度")
    checkEqual(entry?.model, "composer", "模型")
    checkEqual(entry?.detail, "Write ReadPicoFirmwareView", "步骤详情")
    checkEqual(entry?.quotaHint, "Codex 98%", "额度提示")

    // 2) 非法 JSON 拒绝。
    check(AIStatusEntry(json: ["source": "X", "state": "unknown"], now: now) == nil,
          "未知状态拒绝")
    check(AIStatusEntry(json: ["state": "running"], now: now) == nil, "缺少来源拒绝")

    // 3) 展示模型：优先级与摘要。
    let presentation = AIStatusPresentation(entries: [
        AIStatusEntry(source: "DeepSeek", task: "闲置", state: .idle, updatedAt: now),
        AIStatusEntry(source: "Cursor", task: "改代码", state: .running,
                      progress: 0.5, model: "composer", updatedAt: now),
        AIStatusEntry(source: "Qwen", task: "待批准", state: .approval, updatedAt: now)
    ])
    checkEqual(presentation.activeCount, 2, "活动状态计数")
    checkEqual(presentation.primary?.entry.source, "Cursor", "运行中优先于批准")
    check(presentation.summary.contains("2"), "摘要包含活动数")
    check(presentation.primary?.detail.contains("composer") == true, "详情包含模型")
    check(abs((presentation.primary?.progress ?? 0) - 0.5) < 0.0001, "展示进度")

    // 4) 空状态。
    let empty = AIStatusPresentation.empty
    checkEqual(empty.summary, "暂无状态", "空摘要")
    checkEqual(empty.screenTitle, "AI 待命", "空屏幕标题")

    // 5) Codex SQLite 行解析：运行中。
    let running = AIStatusReader.parseCodexRows([
        ["title": "修 Widget", "status": "inprogress",
         "started": now.timeIntervalSince1970 - 30, "completed": NSNull()]
    ], now: now)
    checkEqual(running?.source, "Codex", "Codex 来源")
    checkEqual(running?.state, .running, "Codex 运行中")
    checkEqual(running?.task, "修 Widget", "Codex 任务标题")

    // 6) 完成态在窗口内保留。
    let completed = AIStatusReader.parseCodexRows([
        ["title": "完成项", "status": "completed",
         "started": now.timeIntervalSince1970 - 120,
         "completed": now.timeIntervalSince1970 - 10]
    ], now: now)
    checkEqual(completed?.state, .completed, "最近完成仍显示")

    // 7) 序列化字典保留扩展字段。
    let dict = entry!.dictionary
    checkEqual(dict["source"] as? String, "Cursor", "字典来源")
    checkEqual(dict["model"] as? String, "composer", "字典模型")
    check(abs((dict["progress"] as? Double ?? -1) - 0.42) < 0.0001, "字典进度")
}

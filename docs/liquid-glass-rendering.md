# 彩屏玻璃卡片

离屏玻璃导出约束由 `LinxDisplaySmokeTests`（`--liquid-glass-only`）强制执行。

判断性摘要（无法再缩成断言的部分）：

- 键盘 JPEG 限额与 AI Mac RGB565/JPEG 路径保持既有编码边界
- 玻璃模式不启用固件纯色播放进度覆盖层
- 需要真实 macOS 图形会话；沙箱里“有图”不等于玻璃路径通过

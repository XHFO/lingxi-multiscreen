# Cloudflare 全球热区点阵

产品说明（短）：热区/排行来自站点地区汇总；不下载运行时底图。

**权威约束在代码与测试，不在本文：**

- Natural Earth 源 SHA-256：`Sources/LinxDisplayCore/CloudflareWorldDots.swift` → `sourceSHA256`
- Pico `cloudflare-world-dots.bwm` SHA-256 gate：`scripts/make-app.sh` 与 `scripts/test-agent-context-governance.py`
- 渲染回归：`Tools/run-cloudflare-renderer-review.sh`（若存在）及 Pico board 专项测试

生成点阵：`scripts/build-cloudflare-world-dots.py`（显式本地 GeoJSON 输入）。

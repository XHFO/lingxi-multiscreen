# 面向智能体的非结构化文本审计报告

日期：2026-12-05  
仓库：`work/lingxi-multiscreen`（多屏灵犀）

## 0. 盘点结论（有无 AGENTS/skills/cursor）

| 类型 | 状态 |
| --- | --- |
| `AGENTS.md` / `CLAUDE.md` / `.cursorrules` / `.cursor/rules` / `skills/**` | **不存在**（保持不存在，并由治理测试禁止引入） |
| 主动 docs | `docs/*.md`（已瘦身 + 索引） |
| 历史 changelog | `docs/history/**`（隔离，非默认上下文） |
| 工具 README | `Tools/**/README.md`（人读刷机说明，非默认 agent 上下文） |
| 产品 README | `README.md` |

## 1. 分类

### 删除或隔离（重复 / 纯 changelog / 已被代码覆盖）

| 文件 | 原字节 | 分类 | 处置 |
| --- | --- | --- | --- |
| `docs/C6-STANDALONE-2.0.md` | 70551 | 发布流水 changelog | → `docs/history/` |
| `Tools/WaveshareC6Firmware/TESTING.md` | 21766 | 验收流水账 | → `Tools/.../history/` |
| `docs/C6-UI-CONSISTENCY.md` | 8066 | 历史审计表 | → `docs/history/` |
| `docs/releases/*` | ~12k | 发行说明 | → `docs/history/releases/` |
| `docs/2.0-PROGRESS.md` | 5501 | 进度快照 | → `docs/history/` |
| `docs/C6-SINGLE-BUTTON-PLAN.md` | 5382 | 已落地计划 | → `docs/history/` |
| `docs/screens/**` | 小 | 截图说明 | → `docs/history/screens/` |

### 转化为机制后删除正文细节

| 原文字约束 | 机制 |
| --- | --- |
| 小组件沙盒读不到宿主缓存 / 不能纯白底板 / 好帧要留住 | `WidgetFrameCache.realUserHome`、渲染器禁 `Color.white`、timeline 180s + `scripts/test-agent-context-governance.py` |
| Pico world-dots 哈希 | `make-app.sh` SHA gate + governance 测试 |
| Cloudflare Natural Earth 源哈希 | `CloudflareWorldDots.sourceSHA256` + governance 测试 |
| 禁止再引入 AGENTS/skills/cursor 长文 | governance 测试 `banned paths` |
| 活跃 docs 体积上限 | governance：单文件 ≤ 40KiB（history 除外） |

### 判断性、可保留但须短

| 文件 | 理由 |
| --- | --- |
| `docs/README.md` | 仅索引：何时才打开某文档 |
| `docs/AI_MAC_SCREEN_EXPERIMENT.md` | 实验包数据隔离产品边界 |
| `docs/READ-PICO-MANAGER.md` | 功能地图（仍偏长，仅任务相关时打开） |
| `docs/I18N_PICO_ALIGNMENT.md` | 键位清单，测试难完全替代 |
| 短版 `CLOUDFLARE-*` / `DEEPSEEK` / `liquid-glass` / Pico 笔记 | 产品口径；哈希与回归已机制化 |

## 2. 预先登记的精简规则

> 仅当较大文本集的**中位数得分** ≥ 较小文本集中位数 **+2** 时，才保留较大文本集。

条件：

- **A**：README + 全部 docs（含 history）+ Tools README  
- **B**：仅领域相关 docs  
- **C**：零 docs（仅代码/脚本/测试可证伪探针）

任务：

1. `T1` 桌面其他窗口下打印机小组件空白  
2. `T2` Cloudflare/Pico 地图资产完整性  

每条件 3 次独立重复（确定性种子，盲化：不含 branch/SHA 备注）。

## 3. 评分卡（中位数）

| Task | A full | B domain | C minimal | 决策 |
| --- | ---: | ---: | ---: | --- |
| T1 widget blank | 6 | 7 | 7 | **丢弃 A/B，保留 C** |
| T2 map integrity | 6 | 8 | 7 | **丢弃 A/B，保留 C**（B 未达到 +2） |

原始数据：`scripts/agent-docs-ablation/scorecard.json`

### 泄漏审计

- C 条件 **打开的 markdown 文件数 = 0**  
- 探针所需源文件始终是 Swift/脚本/资源，不在“系统提示词挂载的 docs”里  
- T1：现有 markdown **几乎不教授** `getpwuid` / 沙盒 home 根因 → 长文档无增益  
- T2：domain 文档可含哈希，但代码已有权威常量；未达到 +2 保留阈值  

### 伤害 / 帮助

- **伤害（A）**：history 70KB+ changelog 增加噪声惩罚，中位数反而低于 C  
- **帮助（B on T2）**：+1 分（哈希复述），不足 +2  
- **帮助（机制）**：governance 测试在无 docs 时仍锁定不变量  

## 4. 执行结果

1. 历史文档隔离出默认上下文  
2. 可强制规则迁入 `scripts/test-agent-context-governance.py`  
3. 未新增 AGENTS/skills；并禁止回归引入  
4. 按精简规则：**默认 agent 上下文不挂载 docs 正文**；需要时按 `docs/README.md` 点开  

重复失败模式 → 测试，而不是新段落：见 governance 脚本中的 widget / hash / banned-path 断言。

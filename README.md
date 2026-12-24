# CC-Pstask

**CC-Pstask** 是针对 **Claude Code (CC)** 专门优化与裁剪的纯工程版 [`pstack`](https://github.com/cursor/plugins/tree/main/pstack)（源自 Lauren Tan / `@poteto` 土豆姐的工程技能栈）。

在保留 `pstack` 核心工程严谨性（22 个 Playbooks、24 条第一性工程原则、对抗式评审与形式化验证）的基础上，本项目移除了娱乐/特定 Bot 类非核心技能，并针对 Claude Code 的工具链、子 Agent 调度与代理模型映射做了深度原生适配，同时支持一键跟随上游 `cursor/plugins` 更新。

---

## 核心特性与 Claude Code 专属优化

1. **纯工程核心精简（53 个核心 Skills，剔除 7 个非工程噪音）**
   - **保留**：`poteto-mode`（含 22 个 Playbooks）、`setup-pstack`、`poteto-help`、全部 24 个 `principle-*` 工程原则、以及 26 个核心研发与沟通技能（`architect`、`how`、`why`、`teach`、`blast-radius`、`figure-it-out`、`arena`、`swarm`、`interrogate`、`tdd`、`no-comments`、`unslop`、`technical-writing`、`typescript-best-practices`、`benchmark-checklist`、`correct`、`no-prose`、`create/maintain-verification-skill`、`create/maintain-formal-verification-skill`、`statechart`、`show-me-your-work`、`recall`、`reflect`、`bro`）。
   - **剔除**：`ketchup`、`ketchup-video`、`make-bot-ui`、`automate-me`、`in-your-own-words`、`reframe`、`sharpen`，并清理了 Playbook 中对已剔除技能的引用。
2. **平时零上下文开销，按需触发**
   - 不注入全局强制 `SessionStart` 钩子，简单日常任务零额外 Token 消耗。
   - 52 个技能默认标记 `disable-model-invocation: true`，平时不占用系统提示词，仅在显式调用 `/poteto-mode` 或单项技能时按需通过 `Read` 加载。
3. **Claude Code 原生子 Agent、三层模型与 LayerFS 适配**
   - **修复 `poteto-agent` 模型字段报错并移除 `fable`**：移除了上游 Cursor 专属的 `model: claude-opus-5-5-xhigh-fast` 与 `fable` 引用，统一收敛到 Claude Code 标准三层模型 `opus` / `sonnet` / `haiku` 与 `effort`（`low` / `medium` / `high` / `xhigh`）。
   - **禁用 Git Worktree，全面对接 `/develop-in-layerfs`**：将所有需要分支隔离或并行候选的场景（`arena`、`interrogate`、`swarm`、`opening-a-pr`）统一映射到 LayerFS 分支与 Sandbox，不再创建本地 git worktree。
   - **合入社区稳定性补丁**：`comment-sicko` 与 `no-comments` 对仓库外无法直接核实的第三方/协议约束注释保留并标记为 `REVIEW`，且单次复核拒绝不会直接中断整个执行流。
4. **内置项目级开发同步技能（`/sync-upstream`）**
   - 仓库内自带开发专用技能 `.claude/skills/sync-upstream/SKILL.md` 与 `CLAUDE.md` 规范。在仓库目录下直接运行 `/sync-upstream`，Claude Code 会对比 `SYNC-LOG.md` 的基准 SHA 与上游 `cursor/plugins` 的最新改动、自动甄别新增技能是否属于工程核心、三方智能合并 CC 适配补丁、执行断链校验并同步更新到本机 `~/.claude/`。

---

## 安装方式

### 方式 A：本机全局直装（推荐，支持无前缀 `/poteto-mode`）

直接将技能、子 Agent 与适配层安装到 `~/.claude/` 下，可直接使用 `/poteto-mode`、`/how`、`/why`、`/interrogate` 等短命令：

```bash
git clone https://github.com/Chasen-Liao/CC-Pstask.git ~/Developer/github/CC-Pstask
cd ~/Developer/github/CC-Pstask
./scripts/install-local.sh
```

### 方式 B：通过 Claude Code Plugin Marketplace 安装

在 Claude Code 中运行：

```bash
/plugin marketplace add Chasen-Liao/CC-Pstask
/plugin install cc-pstask@cc-pstask
```

*(注：插件模式安装后命令带有命名空间前缀，如 `/cc-pstask:poteto-mode`)*

---

## 模型与档位配置（`~/.claude/rules/pstack-models.md`）

运行 `./scripts/install-local.sh` 会默认初始化一份高性价比的 **`small` 档位（高低混搭 + 双席异构）** 配置文件 `~/.claude/rules/pstack-models.md`，你也可以随时在 Claude Code 中运行 `/setup-pstack` 切换 `small` / `medium` / `large` 档位：

```markdown
# pstack model configuration. One line per role. Delete a line to fall back to the skill default.
# `inherit-parent` or `auto` as a value: the role runs on the parent chat model (omit the subagent `model` and spawn a general-purpose subagent). Alias entries in a panel list still count toward its fan-out.
# A value `<model> <effort>`, such as `opus medium`, is the Agent tool's `model` and `effort`. Pass both on every spawn.
# defaults: 3
# budget: small (medium)
feature, refactoring: sonnet medium
bug-fix: opus medium
perf-issue: opus medium
hillclimb: opus medium
judgment and prose: opus medium
arena runners: opus low, sonnet medium
arena cross-judge pool: opus low, sonnet medium
swarm workers: haiku low
interrogate reviewers: opus low, sonnet medium
```

---

## 跟随上游更新（开发维护）

本仓库内置了专用的项目级开发维护技能 `.claude/skills/sync-upstream/SKILL.md`（配合 `CLAUDE.md` 使用）。当上游 [`cursor/plugins`](https://github.com/cursor/plugins/tree/main/pstack) 更新时：

1. **使用 Claude Code 智能同步（推荐）**：
   进入 `~/Developer/github/CC-Pstask` 目录启动 Claude Code，直接输入：
   ```text
   /sync-upstream
   ```
   Claude 会自动：
   - 对比 `SYNC-LOG.md` 中的基准 commit SHA 与上游最新 `main` 分支差异；
   - 自动过滤非工程类技能，并对上游新增技能进行工程属性甄别；
   - 将上游改动三方合并到本仓库的 6 个核心 CC 适配文件中（不丢上游新改动、不破坏本机 CC 适配）；
   - 运行完整性与断链校验，更新版本号与 `SYNC-LOG.md`，并调用 `./scripts/install-local.sh` 同步到 `~/.claude/`。

2. **使用脚本快速同步**：
   ```bash
   cd ~/Developer/github/CC-Pstask
   ./scripts/sync-upstream.sh --install-local
   ```

---

## 常用命令速查

| 命令 | 用途 |
| :--- | :--- |
| `/poteto-mode <任务>` | 主入口：自动匹配 22 个工程 Playbooks（Feature / Bug fix / Perf / Refactoring / Babysit 等）并拆解执行 |
| `/how <问题>` | 深入梳理模块架构、运行链路与代码归属 |
| `/why <代码/设计>` | 通过 Git 历史与提交上下文溯源设计动机与历史权衡 |
| `/architect <需求>` | 编码前先设计数据结构、类型签名与模块边界 |
| `/interrogate` | 启动多模型对抗式 Code Review，仅保留经运行验证的真实缺陷 |
| `/arena <任务>` | 多 Agent 并行竞标同一任务，择优融合最佳实现 |
| `/swarm <任务>` | 扇出多个并行 Worker 执行覆盖检查、验证或探索 |
| `/blast-radius` | 分析改动在 diff 之外的潜在破坏面并运行代码验证 |
| `/no-comments` | 清理废话注释与掩盖问题的补丁注释，将约束转化为类型或测试 |
| `/bro` | 用直白大白话重述上一条消息，去掉行话与术语 |
| `/setup-pstack` | 交互式调整各角色模型与推理强度预算（`small` / `medium` / `large`） |

---

## 致谢与许可

- 原作者：[Lauren Tan (`@poteto`)](https://github.com/poteto) — [`cursor/plugins/pstack`](https://github.com/cursor/plugins/tree/main/pstack)
- 社区参考：[`backnotprop/pstack`](https://github.com/backnotprop/pstack)、[`michael-denyer/pstack-claude`](https://github.com/michael-denyer/pstack-claude)
- 许可证：[MIT](./LICENSE)

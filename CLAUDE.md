# CC-Pstask Development Guide (`CLAUDE.md`)

本仓库是针对 **Claude Code (CC)** 深度优化的纯工程版 `pstack`（上游为 [`cursor/plugins/pstack`](https://github.com/cursor/plugins/tree/main/pstack) 及其 `harness/pstack/claude-code`）。

## 1. 维护与上游同步工作流

当需要同步上游更新或在本仓库进行开发维护时，请直接调用本仓库内置的开发技能：

- **命令**：`/sync-upstream`（定义于 `.claude/skills/sync-upstream/SKILL.md`）
- **职责**：
  1. 对比 `SYNC-LOG.md` 中的基准 commit SHA 与上游 `cursor/plugins` 最新 `main` 分支。
  2. 自动过滤非工程类技能，对上游新增技能进行工程属性甄别。
  3. 智能合并上游改动到本仓库定制过的 6 个核心适配文件中，不丢失上游新特性，也不破坏本机的 Claude Code 原生适配。
  4. 执行断链与 schema 校验，更新版本清单并运行 `./scripts/install-local.sh` 同步到 `~/.claude/`。

## 2. 技能裁剪规范

- **保留范围（53 个工程核心技能）**：
  - 主入口与配置：`poteto-mode`（含 22 个 Playbooks）、`setup-pstack`、`poteto-help`
  - 第一性工程原则：全部 24 个 `principle-*` 技能
  - 核心工程与验证技能：26 个（架构、调研、多 Agent 协作、测试、代码清理、形式化验证、审计追踪、`bro`）
- **剔除列表（7 个非工程核心技能）**：
  - `ketchup`, `ketchup-video`, `make-bot-ui`, `automate-me`, `in-your-own-words`, `reframe`, `sharpen`
  - 任何保留技能或 Playbook 中如果引用了上述剔除技能（如 `autopilot-full.md` 中的 `**ketchup**`），必须改写为直接的自然语言描述，严禁留存断链。

## 3. Claude Code 核心适配不变量（Invariants）

1. **`agents/poteto-agent.md`**：不设置 Cursor 专属的 `model: claude-opus-5-5-xhigh-fast` 字段，避免 Claude Code `Agent` 工具报错；仅使用 `opus` / `sonnet` / `haiku` 三档模型（严禁出现 `fable`），由父 Agent 根据 `~/.claude/rules/pstack-models.md` 动态传入。
2. **`agents/comment-sicko.md` & `skills/no-comments/SKILL.md`**：保留社区 `REVIEW` 补丁，对仓库外无法核实的第三方/协议约束注释标记 `REVIEW` 而非直接删除。
3. **`docs/harness/claude-code.md` & 核心技能（`poteto-mode` / `arena` / `interrogate` / `opening-a-pr`）**：适配 `Agent`、`AskUserQuestion`、`TaskCreate`/`TaskUpdate` 工具链；禁用 `git worktree` / `EnterWorktree` / `isolation: "worktree"`，分支隔离统一映射到 `/develop-in-layerfs`。
4. **`skills/setup-pstack/SKILL.md`**：直接生成无 frontmatter 的 `~/.claude/rules/pstack-models.md`，采用 `<model> <effort>` 原生格式（仅 `opus` / `sonnet` / `haiku`），并感知 `~/.claude/settings.json` 中的代理模型映射。

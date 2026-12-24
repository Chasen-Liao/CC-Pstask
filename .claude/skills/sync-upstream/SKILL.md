---
name: sync-upstream
description: 开发维护专用：对比并同步上游 cursor/plugins 的 pstack 更新到 CC-Pstask，自动甄别新增技能、智能合并 Claude Code 适配补丁、校验断链并同步到本机 ~/.claude/。当用户说 /sync-upstream、“同步上游”、“更新 pstack”或维护本仓库时使用。
---

# Sync Upstream (`cursor/plugins/pstack` → `CC-Pstask`)

本技能用于维护 `CC-Pstask` 仓库，将上游 `cursor/plugins`（`pstack` 与 `harness/pstack/claude-code`）的最新改动智能合入本仓库，而不是简单粗暴地全量覆盖。

## 执行步骤

### 1. 检查基准 SHA 与上游变更

1. 读取本仓库 `SYNC-LOG.md` 中最新一条记录的上游 commit SHA（记为 `LAST_SHA`）。
2. 通过 GitHub API 获取上游最新 commit 与变更文件列表：
   ```bash
   NEW_SHA="$(gh api repos/cursor/plugins/commits/main --jq '.sha')"
   gh api "repos/cursor/plugins/compare/${LAST_SHA}...${NEW_SHA}" --jq '.files[] | select(.filename | startswith("pstack/") or startswith("harness/pstack/claude-code/")) | "\(.status)\t\(.filename)"'
   ```
3. 若 `NEW_SHA == LAST_SHA` 且无相关文件变更，直接告知用户当前已是最新上游版本并停止。

### 2. 拉取上游最新代码到临时目录

将上游 `cursor/plugins` 稀疏克隆到临时目录（使用 `${CLAUDE_JOB_DIR:-/tmp}/cc-pstask-upstream`）：

```bash
TMP_UP="${CLAUDE_JOB_DIR:-/tmp}/cc-pstask-upstream"
rm -rf "$TMP_UP"
git clone --depth 1 --filter=blob:none --sparse https://github.com/cursor/plugins.git "$TMP_UP"
git -C "$TMP_UP" sparse-checkout set pstack harness/pstack
```

### 3. 甄别新增/删减的 Skills（工程核心过滤）

对比 `$TMP_UP/harness/pstack/claude-code/skills/` 与本仓库 `skills/` 及已剔除列表：

- **默认剔除的非工程核心技能列表（Excluded List）**：
  `ketchup`, `ketchup-video`, `make-bot-ui`, `automate-me`, `in-your-own-words`, `reframe`, `sharpen`
- 如果上游**新增了技能**：
  1. 阅读该技能的 `SKILL.md`。
  2. 判断它是否属于**硬核工程范畴**（架构设计、调试排障、代码质量、测试验证、形式化验证、并发编排、第一性工程原则）：
     - **属于工程核心**：纳入 `skills/`，并检查其中是否有 Cursor 专属工具名/模型名或对已剔除技能的引用。
     - **属于娱乐/风格复述/特定聊天软件排版**：加入 `CLAUDE.md` 与 `scripts/sync-upstream.sh` 的剔除列表，并检查其他保留技能是否有指向它的链接。

### 4. 同步常规技能并智能三方合并 CC 核心适配文件

1. 对于未做本地定制的常规工程技能与 `docs/guide/`，直接从 `$TMP_UP/harness/pstack/claude-code/` 同步更新。
2. 对于以下 **6 个包含 CC-Pstask 核心适配的文件**，先查看上游在这几个文件上的 diff，将上游的逻辑更新合入，同时**严格保留以下 CC-Pstask 不变量（Invariants）**：
   - `agents/poteto-agent.md`：
     - **严禁**在 frontmatter 中包含 `model: claude-opus-5-5-xhigh-fast` 等 Cursor slug（Claude Code `Agent` 工具仅使用 `opus`/`sonnet`/`haiku`，严禁出现 `fable`）。
     - 引导路径指向 `docs/harness/claude-code.md` 与 `~/.claude/skills/poteto-mode/SKILL.md`（而非 `~/.cursor/plugins/`）。
     - 使用 `Agent` 与 `general-purpose` 替代 `Task` 与 `generalPurpose`。
   - `agents/comment-sicko.md` 与 `skills/no-comments/SKILL.md`：
     - 保留对仓库外第三方依赖/平台/协议约束注释的 `REVIEW` 标记规则（无法在仓库内证伪时标记 `REVIEW` 而非直接删除）。
     - 二次复核被拒时仅回滚被拒项并继续处理已接受项，不中断整个 `/no-comments` 流程。
   - `docs/harness/claude-code.md`、`skills/poteto-mode/SKILL.md`、`skills/arena/SKILL.md`、`skills/interrogate/SKILL.md`、`skills/poteto-mode/playbooks/opening-a-pr.md`：
     - 保持 `<pstack>` 指向 `~/.claude`（直装模式）或插件目录，`Task` → `Agent`，`AskQuestion` → `AskUserQuestion`，todolist → `TaskCreate` / `TaskUpdate`。
     - 严禁出现 `fable` 模型，仅使用 `opus` / `sonnet` / `haiku`。
     - 严禁使用 `git worktree` / `EnterWorktree` / `isolation: "worktree"`，所有分支隔离与并行候选统一映射到 `/develop-in-layerfs`。
     - 保留 `cursor-team-kit`（`/deslop`、`control-ui`、`control-cli`）在 Claude Code 下的本地替代说明。
   - `skills/setup-pstack/SKILL.md`：
     - 直接读写 `~/.claude/rules/pstack-models.md`（无 frontmatter），采用 Claude Code 原生 `<model> <effort>` 格式（仅限 `opus` / `sonnet` / `haiku`），并支持识别 `~/.claude/settings.json` 中的代理模型映射。
   - `skills/poteto-mode/playbooks/*.md`（特别是 `autopilot-full.md`）：
     - 确保没有任何 Playbook 引用被剔除的技能（例如将 `per the **ketchup** skill` 替换为 `in plain words`）。

### 5. 完整性校验（Gate Checks）

在提交前运行以下检查，全部通过才算完成：

```bash
# 1. 确保 agents/ 下没有任何非法的 Cursor model slug
! grep -rn '^model: claude-' agents/

# 2. 确保保留的 skills/ 中没有引用已被剔除的技能
! grep -rnE '\*\*(ketchup|ketchup-video|make-bot-ui|automate-me|in-your-own-words|reframe|sharpen)\*\*' skills/
```

### 6. 更新版本号、同步日志与本机 `~/.claude/`

1. 读取 `$TMP_UP/harness/pstack/claude-code/.claude-plugin/plugin.json` 的 `version`，同步更新到本仓库的：
   - `plugin.json`
   - `.claude-plugin/plugin.json`
   - `.claude-plugin/marketplace.json`
2. 在 `SYNC-LOG.md` 中追加本次同步记录（包含日期、完整与短 `NEW_SHA`、上游版本号、以及本次上游改动摘要）。
3. 运行 `./scripts/install-local.sh`，将最新改动同步安装到本机 `~/.claude/`。
4. 清理临时目录 `$TMP_UP`，向用户汇报本次上游更新了哪些技能或规则。

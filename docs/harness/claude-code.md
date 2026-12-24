# CC-Pstask in Claude Code

pstack skills use Cursor names. In Claude Code, read this file once per session, then map each Cursor name in a skill with the tables below. `<pstack>` means the folder that holds `skills/`, `agents/`, and `docs/` (`~/.claude` when installed via `./scripts/install-local.sh`, or the plugin root under `~/.claude/plugins/` when installed via `/plugin install`). If a Cursor field has no row, drop it and say so. Never pass a field or value the tool schema rejects.

## Tools

| Cursor | Claude Code |
| --- | --- |
| `Task` | `Agent` |
| `AskQuestion` | `AskUserQuestion`. In `-p` mode or autonomous background sessions where interactive prompts are unavailable, ask in plain text. |
| Open a todolist, or copy steps into the todolist tool | Use `TaskCreate` / `TaskUpdate` (or `TodoWrite` if offered). Otherwise keep the list in your reply and update it at each phase. |
| Run another pstack skill (`/name` or "the **name** skill") | `Read` `<pstack>/skills/<name>/SKILL.md` and follow it. Most pstack skills set `disable-model-invocation: true`, so read their `SKILL.md` directly via `Read`. When you tell the user to type it, write `/<name>` (or `/cc-pstask:<name>` if installed as a plugin). |
| `Grep`, `Glob` | `Bash` with `rg` / `find` when the session has no `Grep` or `Glob`. |

## Subagent fields & Branch Isolation (LayerFS, NEVER Git Worktree)

**CRITICAL:** Never call `EnterWorktree` or `ExitWorktree`, never pass `isolation: "worktree"` on an `Agent` call, and never run `git worktree` commands. Whenever a skill or playbook asks for a git worktree, a fresh worktree, `environment: "cloud"`, or isolated candidate/worker trees (`arena`, `interrogate`, `swarm`, `hillclimb`, `opening-a-pr`), use **`/develop-in-layerfs`** (`~/.claude/skills/develop-in-layerfs/SKILL.md` and `examples/multi-agent.md`) to isolate work on a LayerFS Branch (`layerfs branch fork --caller <caller> <project> <branch>`) and run builds/tests in a LayerFS Sandbox (`layerfs workspace mount` + `layerfs workspace exec`).

| Cursor | Claude Code |
| --- | --- |
| `subagent_type: generalPurpose` | `subagent_type: "general-purpose"` |
| `poteto-agent`, `comment-sicko` | `subagent_type: "poteto-agent"`, `subagent_type: "comment-sicko"` (or `"cc-pstask:poteto-agent"` / `"cc-pstask:comment-sicko"` when installed as a plugin; check the session's available agent types). |
| The `model:` line in `poteto-agent`'s file | Omitted in `agents/poteto-agent.md`. Pass `model` and `effort` on every `Agent` call that spawns `poteto-agent`, mapped with the Models table below. |
| `readonly: true` | `subagent_type: "Explore"`. It keeps `Bash`, so the brief also says "do not edit files", and you check `git status` afterward. |
| `readonly: false` | `general-purpose` (or `poteto-agent` for playbook steps). It keeps the session's MCP servers. |
| `environment: "cloud"` or "in a fresh worktree" | **Never use `isolation: "worktree"` or `git worktree`.** Follow `/develop-in-layerfs` (`~/.claude/skills/develop-in-layerfs/SKILL.md` and `examples/multi-agent.md`): fork a LayerFS Branch (`layerfs branch fork --caller <caller> <project> <task>`) per worker/candidate. |
| `environment: "local"` | Omit. |
| `cloud_base_branch: <b>` | Tell the worker to fork its LayerFS Branch from `<b>` (or check out `<b>` in place if not in LayerFS). |
| `run_in_background: true` | Omit (in Claude Code subagents run in background and notify when done). |
| `resume` | Use `SendMessage` with the agent's ID/name to continue a previously spawned agent, or spawn a new agent and paste the earlier result into its brief. |
| `file_attachments` | List the paths in the brief. |

## Models

| Cursor | Claude Code |
| --- | --- |
| `claude-<family>-<version>-<effort>[-fast]`, such as `claude-opus-5-5-xhigh` | `model: "opus"` and `effort: "xhigh"`. `model` takes only `opus`, `sonnet`, `haiku` (never pass `fable`). Drop `-fast`. |
| `claude-fable-*` | Map to `model: "opus"` with the corresponding `effort`. Never pass `fable`. |
| A `gemini-*` or other non-Claude slug | Omit `model` so the agent runs on the session model, and say so. |
| `auto` or `inherit-parent` | Omit `model`. |
| The `pstack-models.mdc` rule, `~/.cursor/rules/pstack-models.mdc` | `~/.claude/rules/pstack-models.md`. Claude Code loads it into every new session, so its role lines are already in context. If they are not, read the file. If the file or the role's line is missing, use the skill's default slug. |
| A role value `<model> <effort>`, such as `opus high` | `model: "opus"` and `effort: "high"`. |
| A role value `inherit-parent <effort>`, such as `inherit-parent medium` | Omit `model`, and pass `effort: "medium"`. |

## setup-pstack

Claude Code loads every `.md` file in `~/.claude/rules/` into each new session, so `setup-pstack` writes its rule to `~/.claude/rules/pstack-models.md`.

- Detect. The detected models are `opus`, `sonnet`, `haiku` (never `fable`), each with an effort from `low`, `medium`, `high`, `xhigh`, `max`. Write a real model as `<model> <effort>`, such as `opus medium`.
- Defaults. Map each default slug with the rows above: `claude-opus-5-5-xhigh-fast` is `opus xhigh`, `claude-opus-5-5-high-fast` is `opus high`, `claude-fable-5-2-high` is `opus high`, and `gemini-4-neon-xhigh` is `sonnet high` (or `inherit-parent`).
- Write. Write `~/.claude/rules/pstack-models.md` with no frontmatter, then the comment lines, the `# defaults: 3` line, the `# budget` line, and one line per role. Overwrite the whole file.

## Paths

| Cursor | Claude Code |
| --- | --- |
| `.cursor/skills/`, `~/.cursor/skills/` | `.claude/skills/`, `~/.claude/skills/` |
| `~/.cursor/plugins/`, `.cursor-plugin/plugin.json` | `~/.claude/plugins/`, `.claude-plugin/plugin.json` |
| `.cursor/rules/*.mdc`, always-applied rules | `CLAUDE.md`, or `AGENTS.md` when no `CLAUDE.md` exists. Claude Code never reads `.mdc` files. The model rule `~/.claude/rules/pstack-models.md` is loaded automatically from `~/.claude/rules/`. |
| `https://github.com/cursor/plugins/blob/main/pstack/<path>` | `<pstack>/<path>` when that file exists (`skills/`, `docs/guide/`). Read the local copy and never fetch it. Give the user the URL when they need a link. |
| Transcripts in `~/.cursor/projects/<slug>/agent-transcripts/` | `~/.claude/projects/<slug>/<session>.jsonl`. The slug is the workspace path with each `/` and `.` changed to `-`, so `/Users/you/proj` is `-Users-you-proj`. The newest `.jsonl` directly in that folder is the current session. Its `<session>/subagents/` folder holds subagent transcripts. Read only this workspace's folder. |

## Cursor-only features

Claude Code has no Cursor Automations, Bugbot, Cursor cloud agents, or `cursor-team-kit` (`/deslop`, `control-ui`, `control-cli`), and Git Worktrees are disabled in favor of `/develop-in-layerfs`. When a step needs one:
- For any `worktree` / `git worktree` / `worktree-cleanup` step: use `/develop-in-layerfs` (`layerfs branch fork`, `layerfs workspace mount/exec/unmount`) instead of git worktrees.
- For `/deslop` (from `cursor-team-kit`): reread the diff yourself and apply the `unslop` and `no-comments` rules directly, or run `/simplify`.
- For `control-ui` / `control-cli` (from `cursor-team-kit`): use the project's verification skill or Claude Code's built-in `/run` skill.
- For Cursor Automations, Bugbot, or Cursor cloud dashboard steps: put one line in your reply, `Skipped in Claude Code: <step>. <reason>.`, then go on to the next step. Do not stop, ask, or retry.

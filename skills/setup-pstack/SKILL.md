---
name: setup-pstack
description: Configure which models pstack uses per role and at what reasoning budget. Detects your available models and writes `~/.claude/rules/pstack-models.md` to override the skill defaults. Use for /setup-pstack, "configure pstack models", "pstack budget", or changing pstack's model choices.
---

# Setup pstack

In Claude Code, read [the Claude Code adapter](../../docs/harness/claude-code.md) once per session before you follow this skill.

Write `~/.claude/rules/pstack-models.md`, which Claude Code loads into every new session to set pstack's model and reasoning effort per role.

## Model values in Claude Code

In Claude Code, the `Agent` tool takes a family alias (`opus`, `sonnet`, `haiku`) as `model` (never use `fable`) and a reasoning level (`low`, `medium`, `high`, `xhigh`, `max`) as `effort`. Write each real value as `<model> <effort>`, such as `opus medium`, `sonnet medium`, or `haiku low`. The aliases `inherit-parent` and `auto` mean the subagent runs on the parent session's model (omit `model` on the `Agent` call).

## Steps

### 1. Detect available models

Use the three Claude Code model tiers (`opus`, `sonnet`, `haiku`) and `effort` values (`low`, `medium`, `high`, `xhigh`) from the `Agent` tool schema in this session. Also check `~/.claude/settings.json` for proxy model mappings (`ANTHROPIC_DEFAULT_OPUS_MODEL`, `ANTHROPIC_DEFAULT_SONNET_MODEL`, `ANTHROPIC_DEFAULT_HAIKU_MODEL`). Never offer or write `fable`. The aliases `inherit-parent` and `auto` are always valid.

### 2. Load current state

If `~/.claude/rules/pstack-models.md` already exists, read it and treat its `# budget` line and its role values as the current choices. Replace any legacy `fable` entry with `opus`. Otherwise start from the defaults in step 5. Drop any retired role lines not in step 5.

### 3. Budget, map, and confirm

**(a) Ask for a budget.** Prefer `AskUserQuestion` over free text. Offer these three options:

- `large — xhigh reasoning`
- `medium — high reasoning`
- `small — medium reasoning`

**(b) Apply it.** Each role has a target effort moved by the budget along `xhigh` > `high` > `medium` > `low`:
- `large` keeps default efforts (`xhigh` for single-agent roles, `high` for panel and swarm roles).
- `medium` lowers by 1 step (`high` for single-agent roles, `medium` for panel and swarm roles).
- `small` lowers by 2 steps (`medium` for single-agent roles, `low` for panel and swarm roles).

**(c) Show the roles and confirm.** Show every role with its mapped `<model> <effort>` and ask whether to accept as-is or customize specific roles.

### 4. Validate

Every real value written must use a valid Claude Code `Agent` model (`opus`, `sonnet`, `haiku`) and effort (`low`, `medium`, `high`, `xhigh`), or `inherit-parent` / `auto`. Never write `fable`.

### 5. Write the rule

Write `~/.claude/rules/pstack-models.md` without frontmatter. Overwrite the whole file so re-runs stay idempotent. Example shape for `small` budget:

```markdown
# pstack model configuration. One line per role. Delete a line to fall back to the skill default.
# `inherit-parent` or `auto` as a value: the role runs on the parent chat model (omit Agent `model`). Alias entries in a panel list still count toward its fan-out.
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

### 6. Confirm

Tell the user `~/.claude/rules/pstack-models.md` was written and applies to new sessions. Re-running `/setup-pstack` updates it.

### 7. Offer a verification skill (optional)

Check whether the project has a way to drive the real app for proof (a `verify-*` skill, or an existing harness). If not, offer once: "want a project-local verification skill, so agents can drive the app the way a user does and prove changes work? I can generate one with /create-verification-skill."

### 8. Offer a formal verification skill (optional)

Check whether the project already has a formal verification skill. If not, offer once: "want a formal verification skill, so agents can prove a key property of your code holds in every case in scope, not only the cases tests reach? I can generate one with /create-formal-verification-skill."

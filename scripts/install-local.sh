#!/usr/bin/env bash
set -euo pipefail

# Installs CC-Pstask directly into ~/.claude/ (Scheme A: global bare slash commands)
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CLAUDE_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"

mkdir -p "$CLAUDE_DIR/skills" "$CLAUDE_DIR/agents" "$CLAUDE_DIR/docs" "$CLAUDE_DIR/rules"

echo "==> Copying 53 core engineering skills to $CLAUDE_DIR/skills/..."
for d in "$REPO_ROOT"/skills/*; do
  name="$(basename "$d")"
  rm -rf "$CLAUDE_DIR/skills/$name"
  cp -R "$d" "$CLAUDE_DIR/skills/$name"
done

echo "==> Copying subagents (poteto-agent, comment-sicko) to $CLAUDE_DIR/agents/..."
cp -R "$REPO_ROOT"/agents/* "$CLAUDE_DIR/agents/"

echo "==> Copying Claude Code harness adapter and guides to $CLAUDE_DIR/docs/..."
cp -R "$REPO_ROOT"/docs/* "$CLAUDE_DIR/docs/"

if [[ ! -f "$CLAUDE_DIR/rules/pstack-models.md" ]]; then
  echo "==> Initializing default 'small' tier model config at $CLAUDE_DIR/rules/pstack-models.md..."
  cat > "$CLAUDE_DIR/rules/pstack-models.md" <<'EOF'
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
swarm workers: sonnet low
interrogate reviewers: opus low, sonnet medium
EOF
else
  echo "==> Keeping existing $CLAUDE_DIR/rules/pstack-models.md (run /setup-pstack in Claude Code to reconfigure)."
fi

echo "==> CC-Pstask successfully installed into $CLAUDE_DIR!"

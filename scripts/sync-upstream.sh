#!/usr/bin/env bash
set -euo pipefail

# CC-Pstask Upstream Sync Script
# Pulls latest pstack from cursor/plugins, retains the 53 core engineering skills,
# applies Claude Code native adaptations & community patches, and optionally
# syncs into ~/.claude/ when passed --install-local.

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

INSTALL_LOCAL=false
if [[ "${1:-}" == "--install-local" ]]; then
  INSTALL_LOCAL=true
fi

echo "==> [1/5] Fetching upstream cursor/plugins (pstack & harness/pstack)..."
git clone --depth 1 --filter=blob:none --sparse https://github.com/cursor/plugins.git "$TMP_DIR/cursor-plugins"
(
  cd "$TMP_DIR/cursor-plugins"
  git sparse-checkout set pstack harness/pstack
)

UPSTREAM_SHA="$(cd "$TMP_DIR/cursor-plugins" && git rev-parse --short HEAD)"
UPSTREAM_DATE="$(cd "$TMP_DIR/cursor-plugins" && git log -1 --format=%cs)"
UPSTREAM_VERSION="$(jq -r '.version' "$TMP_DIR/cursor-plugins/harness/pstack/claude-code/.claude-plugin/plugin.json")"

echo "    Upstream commit: $UPSTREAM_SHA ($UPSTREAM_DATE), version: $UPSTREAM_VERSION"

echo "==> [2/5] Filtering to core engineering skills (excluding non-core fluff skills)..."
EXCLUDE_REGEX="^(ketchup|ketchup-video|make-bot-ui|automate-me|in-your-own-words|reframe|sharpen)$"
SRC_CC="$TMP_DIR/cursor-plugins/harness/pstack/claude-code"

rm -rf "$REPO_ROOT/skills" "$REPO_ROOT/docs"
mkdir -p "$REPO_ROOT/skills" "$REPO_ROOT/docs"

for d in "$SRC_CC"/skills/*; do
  name="$(basename "$d")"
  if [[ ! "$name" =~ $EXCLUDE_REGEX ]]; then
    cp -R "$d" "$REPO_ROOT/skills/$name"
  fi
done

cp -R "$SRC_CC"/docs/* "$REPO_ROOT/docs/"

echo "==> [3/5] Applying CC-Pstask Claude Code optimizations & patches..."

# 3a. Clean up excluded 'ketchup' reference in autopilot-full.md
if [[ -f "$REPO_ROOT/skills/poteto-mode/playbooks/autopilot-full.md" ]]; then
  perl -i -pe 's/per the \*\*ketchup\*\* skill/in plain words/g' "$REPO_ROOT/skills/poteto-mode/playbooks/autopilot-full.md"
fi

# 3b. Restore CC-Pstask optimized files (agents, claude-code adapter, setup-pstack, no-comments, LayerFS & no-fable adaptations)
git -C "$REPO_ROOT" checkout HEAD -- \
  agents/poteto-agent.md \
  agents/comment-sicko.md \
  docs/harness/claude-code.md \
  skills/setup-pstack/SKILL.md \
  skills/no-comments/SKILL.md \
  skills/poteto-mode/SKILL.md \
  skills/poteto-mode/playbooks/opening-a-pr.md \
  skills/arena/SKILL.md \
  skills/interrogate/SKILL.md 2>/dev/null || true

echo "==> [4/5] Updating version in plugin manifests and SYNC-LOG.md..."
for manifest in "$REPO_ROOT/plugin.json" "$REPO_ROOT/.claude-plugin/plugin.json"; do
  jq --arg v "$UPSTREAM_VERSION" '.version = $v' "$manifest" > "$manifest.tmp" && mv "$manifest.tmp" "$manifest"
done

jq --arg v "$UPSTREAM_VERSION" '.plugins[0].version = $v' "$REPO_ROOT/.claude-plugin/marketplace.json" > "$REPO_ROOT/.claude-plugin/marketplace.json.tmp" \
  && mv "$REPO_ROOT/.claude-plugin/marketplace.json.tmp" "$REPO_ROOT/.claude-plugin/marketplace.json"

SYNC_ENTRY="- **$(date +%Y-%m-%d)**: Synced with \`cursor/plugins@$UPSTREAM_SHA\` (upstream version \`$UPSTREAM_VERSION\`, commit date \`$UPSTREAM_DATE\`)."
if ! grep -q "$UPSTREAM_SHA" "$REPO_ROOT/SYNC-LOG.md" 2>/dev/null; then
  echo "$SYNC_ENTRY" >> "$REPO_ROOT/SYNC-LOG.md"
fi

SKILL_COUNT="$(ls -1 "$REPO_ROOT/skills" | wc -l | tr -d ' ')"
echo "    Synced $SKILL_COUNT core engineering skills at version $UPSTREAM_VERSION."

if [[ "$INSTALL_LOCAL" == "true" ]]; then
  echo "==> [5/5] Installing updated skills, agents, and docs to ~/.claude/..."
  "$REPO_ROOT/scripts/install-local.sh"
else
  echo "==> [5/5] Done! Run './scripts/install-local.sh' to sync changes to ~/.claude/."
fi

#!/usr/bin/env bash
# Install / update the Claude Code status line from github.com/RDWNetworksCom/claude-statusline.
#   curl -fsSL https://raw.githubusercontent.com/RDWNetworksCom/claude-statusline/main/install.sh | bash
# Downloads statusline.sh to ~/.claude/ and points ~/.claude/settings.json at it.
# Other settings are left untouched. Safe to re-run to update.
set -euo pipefail

RAW_BASE="https://raw.githubusercontent.com/RDWNetworksCom/claude-statusline/main"
DIR="$HOME/.claude"
TARGET="$DIR/statusline.sh"
SETTINGS="$DIR/settings.json"

command -v jq   >/dev/null || { echo "✗ jq is required (apt install jq / brew install jq)"; exit 1; }
command -v curl >/dev/null || { echo "✗ curl is required"; exit 1; }
mkdir -p "$DIR"

tmp=$(mktemp)
trap 'rm -f "$tmp" "$tmp.json"' EXIT
curl -fsSL "$RAW_BASE/statusline.sh" -o "$tmp"
bash -n "$tmp" || { echo "✗ downloaded script failed a syntax check; nothing changed"; exit 1; }

if [[ -f "$TARGET" ]] && ! cmp -s "$tmp" "$TARGET"; then
  cp "$TARGET" "$TARGET.prev"
  echo "• previous script saved as $TARGET.prev"
fi
install -m 755 "$tmp" "$TARGET"
echo "✓ installed $TARGET"

[[ -s "$SETTINGS" ]] || echo '{}' > "$SETTINGS"
jq '.statusLine = {"type":"command","command":"~/.claude/statusline.sh","padding":0,"timeout":10}' \
  "$SETTINGS" > "$tmp.json"
cat "$tmp.json" > "$SETTINGS"   # keep the file's existing permissions
echo "✓ statusLine set in $SETTINGS"

echo '{"model":{"display_name":"test"},"workspace":{"current_dir":"'"$HOME"'"}}' | "$TARGET" >/dev/null \
  && echo "✓ test render OK — the status line appears after Claude's next reply"

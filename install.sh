#!/usr/bin/env bash
# Installs the grandMA3 Claude bridge on macOS.
#
#   ./install.sh
#
# Run it again after pulling or editing the repo: it copies the latest files into MA.
# If the repo was cloned straight into the MA plugins folder, nothing is copied.
set -euo pipefail

REPO="$(cd "$(dirname "$0")" && pwd)"
LIBRARY="$HOME/MALightingTechnology/gma3_library"
PLUGINS="$LIBRARY/datapools/plugins"
MAILBOX="$PLUGINS/claude_mailbox"

step() { printf '\n\033[36m== %s\033[0m\n' "$1"; }

step "Python"
PYTHON=""
for candidate in /opt/homebrew/bin/python3 /usr/local/bin/python3 python3; do
  if command -v "$candidate" >/dev/null 2>&1 &&
     exe="$("$candidate" -c 'import sys; assert sys.version_info >= (3, 8); print(sys.executable)' 2>/dev/null)"; then
    PYTHON="$exe"
    break
  fi
done
if [ -z "$PYTHON" ]; then
  echo "No Python 3 found. Install it (brew install python, or xcode-select --install), then run this again." >&2
  exit 1
fi
echo "Using $PYTHON"

step "MA library"
if [ ! -d "$LIBRARY" ]; then
  echo "No grandMA3 library at $LIBRARY. Install grandMA3 onPC and start it once, then run this again." >&2
  exit 1
fi
mkdir -p "$PLUGINS"
echo "$PLUGINS"

step "Copying files"
if [ "$(cd "$PLUGINS" && pwd -P)" = "$(cd "$REPO" && pwd -P)" ]; then
  echo "Repo is the plugins folder, nothing to copy."
else
  for f in ClaudeMailbox.lua ClaudeMailbox.xml ClaudeMailbox25.lua ClaudeMailbox25.xml \
           claude_mailbox/ma3.py claude_mailbox/ma3_mcp.py \
           claude_mailbox/dashboard/index.html claude_mailbox/dashboard/server.py; do
    mkdir -p "$(dirname "$PLUGINS/$f")"
    cp "$REPO/$f" "$PLUGINS/$f"
    echo "  $f"
  done
fi

step "Mailbox folders"
(cd "$MAILBOX" && mkdir -p requests responses archive v25/requests v25/responses v25/archive)
echo "$MAILBOX"

step "Claude Code (.mcp.json)"
"$PYTHON" - "$REPO/.mcp.json" "$PYTHON" "$MAILBOX/ma3_mcp.py" <<'EOF'
import json, sys
path, python, server = sys.argv[1:]
config = {"mcpServers": {
    "grandma3": {"command": python, "args": [server]},
    "grandma3-25": {"command": python, "args": [server], "env": {"MA3_MAILBOX": "v25"}},
}}
with open(path, "w") as f:
    f.write(json.dumps(config, indent=2) + "\n")
EOF
echo "Wrote $REPO/.mcp.json"

step "Plugin status"
echo "  2.5 (ClaudeMailbox25):   $(MA3_MAILBOX=v25 "$PYTHON" "$MAILBOX/ma3.py" status 2>&1 | head -n 1 || true)"
echo "  2.3/2.4 (ClaudeMailbox): $("$PYTHON" "$MAILBOX/ma3.py" status 2>&1 | head -n 1 || true)"

printf '\n\033[32m%s\033[0m\n' "Done. In grandMA3 onPC:
  1. In the Plugins pool, import ClaudeMailbox25 (2.5) or ClaudeMailbox (2.3/2.4).
     If it was imported before, stop it and re-import so MA picks up the new Lua.
  2. On the command line: Plugin \"ClaudeMailbox25\" \"start\"   (or \"confirm\" to approve each request)
Then restart Claude Code in this folder so it loads .mcp.json."

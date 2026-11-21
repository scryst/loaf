#!/bin/sh
# Claude Code hook for Loaf: `loaf-busy-hook.sh touch` (UserPromptSubmit, PreToolUse, PostToolUse) marks this session as
# working, `loaf-busy-hook.sh remove` (Stop, SessionEnd) clears it. The hook JSON arrives on stdin; only session_id is used.
# Loaf counts a session busy while its file was touched in the last 3 minutes. Always exits 0: it must never fail or slow a session.
# It runs on every prompt and tool call, so it reads at most 4 KB of stdin: session_id comes first in the payload, and a
# byte-by-byte shell loop cost 53 s on a 229 KB PostToolUse payload (review-loaf, 12:0x PT), past the 2 s hook timeout.
d="$HOME/Library/Application Support/Loaf/busy"
input=$(/usr/bin/head -c 4096)
case "$input" in *'"session_id"'*) ;; *) exit 0 ;; esac
id=${input#*\"session_id\"}
id=${id#*\"}
id=${id%%\"*}
case "$id" in ''|*[!A-Za-z0-9_-]*) exit 0 ;; esac
case "$1" in
  touch) [ -d "$d" ] || /bin/mkdir -p "$d" 2>/dev/null; : > "$d/$id" 2>/dev/null ;;
  remove) /bin/rm -f "$d/$id" 2>/dev/null ;;
esac
exit 0

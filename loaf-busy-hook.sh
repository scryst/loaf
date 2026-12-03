#!/bin/sh
# Agent hook for Loaf: `loaf-busy-hook.sh touch` marks this session as working, `loaf-busy-hook.sh remove` clears it.
# Claude Code runs it on UserPromptSubmit, PreToolUse and PostToolUse (touch) and Stop and SessionEnd (remove), and its
# payload names the session `session_id`. Antigravity (Gemini, app and `agy` CLI) runs it on PreInvocation (touch, before
# every model call) and Stop (remove), and names it `conversationId`; without it a lid-shut Mac slept under a working Gemini.
# The hook JSON arrives on stdin and only the id is used. Loaf counts a session busy while its file was touched in the last
# 3 minutes. Always exits 0: it must never fail or slow a session.
# It reads at most 64 KB of stdin with no byte loop: a byte-by-byte shell loop cost 53 s on a 229 KB PostToolUse payload
# (review-loaf, 12:0x PT), past the 2 s hook timeout, and Antigravity can put a long `lastUserInput` ahead of the id.
d="$HOME/Library/Application Support/Loaf/busy"
# A prompt or command quoted in the payload can name either key, but only as \"key\": dropping every escaped quote first
# leaves only real keys, and the first of them wins.
input=$(/usr/bin/head -c 65536 | /usr/bin/sed 's/\\"//g')
before_s=${input%%\"session_id\"*}
before_c=${input%%\"conversationId\"*}
if [ "${#before_s}" -lt "${#input}" ] && [ "${#before_s}" -le "${#before_c}" ]; then id=${input#*\"session_id\"}
elif [ "${#before_c}" -lt "${#input}" ]; then id=${input#*\"conversationId\"}
else exit 0
fi
id=${id#*\"}
id=${id%%\"*}
case "$id" in ''|*[!A-Za-z0-9_-]*) exit 0 ;; esac
case "$1" in
  touch) [ -d "$d" ] || /bin/mkdir -p "$d" 2>/dev/null; : > "$d/$id" 2>/dev/null ;;
  remove) /bin/rm -f "$d/$id" 2>/dev/null ;;
esac
exit 0

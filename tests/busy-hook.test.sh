#!/bin/sh
# loaf-busy-hook.sh reads the session id from a Claude Code payload (session_id) and an Antigravity payload
# (conversationId, after a long lastUserInput), refuses an id that is not a plain name, and removes the file on remove.
repo=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT
busy="$tmp/Library/Application Support/Loaf/busy"
fail=0
run() { HOME="$tmp" sh "$repo/loaf-busy-hook.sh" "$1"; }
expect() { if [ "$1" = "$2" ]; then :; else echo "FAIL: $3 (got '$1', want '$2')"; fail=1; fi; }

printf '{"session_id":"claude-1","hook_event_name":"PreToolUse","tool_input":{"command":"echo \\"conversationId\\": x"}}' | run touch
expect "$(ls "$busy" 2>/dev/null)" "claude-1" "Claude payload names its own session"

long=$(head -c 20000 /dev/zero | tr '\0' 'a')
printf '{"lastUserInput":"%s says \\"session_id\\" here","conversationId":"721e725d-1429-4c62-a75e-0e015dceb2cd","hookEventName":"PreInvocation"}' "$long" | run touch
[ -e "$busy/721e725d-1429-4c62-a75e-0e015dceb2cd" ] || { echo "FAIL: Antigravity payload with a long prompt ahead of the id"; fail=1; }
[ -e "$busy/ here" ] && { echo "FAIL: a quoted key name in the prompt became an id"; fail=1; }

printf '{"conversationId":"../etc"}' | run touch
[ -e "$tmp/Library/Application Support/Loaf/etc" ] && { echo "FAIL: a path id escaped the busy folder"; fail=1; }

printf '{"hookEventName":"Stop","conversationId":"721e725d-1429-4c62-a75e-0e015dceb2cd"}' | run remove
[ -e "$busy/721e725d-1429-4c62-a75e-0e015dceb2cd" ] && { echo "FAIL: remove left the Antigravity file"; fail=1; }

printf 'not json' | run touch; expect "$?" "0" "a payload with no id still exits 0"
[ $fail = 0 ] && echo "busy-hook: ok"
exit $fail

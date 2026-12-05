#!/usr/bin/env bash
file="$1"; line="${2:-1}"; col="${3:-1}"
base="/tmp/hx-godot.sock"

# Serialize concurrent invocations
exec 9>/tmp/hx-godot.lock
flock 9

# Kitty may append its PID to the socket name, so glob for it
find_sock() {
  for s in "$base"*; do
    [ -S "$s" ] || continue
    kitten @ --to "unix:$s" ls >/dev/null 2>&1 && { echo "$s"; return 0; }
  done
  return 1
}

sock=$(find_sock)

if [ -n "$sock" ]; then
  kitten @ --to "unix:$sock" send-key --match all escape
  sleep 0.05
  kitten @ --to "unix:$sock" send-text --match all \
    ":open ${file}:${line}:${col}"$'\r'
  kitten @ --to "unix:$sock" focus-window --match all
else
  kitty --listen-on "unix:$base" -o allow_remote_control=socket-only \
    hx "${file}:${line}:${col}" 9>&- &
  # Wait up to ~5s for the socket so a quick second call finds it
  for _ in $(seq 50); do
    sleep 0.1
    find_sock >/dev/null && break
  done
fi

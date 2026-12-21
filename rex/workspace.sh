#!/bin/sh
# Create a Rex workspace session: two tabs, each with two vertical split panes
# (side by side, separated by a vertical divider).
#
# Usage: workspace.sh [-S HOST] LABEL DIR [ICON]
#   -S HOST  create the session on a Rex host (label or ssh://address)
#   LABEL    session (workspace) name
#   DIR      working directory for every pane
#   ICON     optional emoji prefix for the session label, e.g. '💼'
#
# Examples:
#   workspace.sh Clients ~/clients 💼
#   workspace.sh -S ssh://dell-xps Personal ~/personal 🏠
#
# Requires: rex, jq
set -eu

host=
if [ "${1:-}" = "-S" ]; then
  host=$2
  shift 2
fi

if [ $# -lt 2 ] || [ $# -gt 3 ]; then
  echo "usage: $(basename "$0") [-S HOST] LABEL DIR [ICON]" >&2
  exit 1
fi

label=$1
dir=$2
icon=${3:-}

if [ -n "$icon" ]; then
  label="$icon $label"
fi

# Fail early if the directory doesn't exist (rex would silently fall back to $HOME).
if [ -z "$host" ] && [ ! -d "$dir" ]; then
  echo "$(basename "$0"): no such directory: $dir" >&2
  exit 1
fi

# With -S, check the host answers before building anything.
if [ -n "$host" ]; then
  rex -S "$host" ls >/dev/null 2>&1 || {
    echo "$(basename "$0"): cannot reach host $host" >&2
    exit 1
  }
fi

# First tab comes with the session; split it into two vertical panes.
first=$(rex ${host:+-S "$host"} new "$label" -c "$dir" --window Terminal --json)
session=$(printf '%s' "$first" | jq -er '.session_id')
window=$(printf '%s' "$first" | jq -er '.initial_windows[0].window_id')
anchor=$(printf '%s' "$first" | jq -er '.initial_windows[0].block_ids[0]')
rex ${host:+-S "$host"} split -s "$session" -w "$window" -b "$anchor" -c "$dir" --split=right --ratio 50 --focus=false >/dev/null

# Second tab, same layout.
second=$(rex ${host:+-S "$host"} window new Terminal -s "$session" -c "$dir" --focus=false --json)
window=$(printf '%s' "$second" | jq -er '.window_id')
anchor=$(printf '%s' "$second" | jq -er '.block_ids[0]')
rex ${host:+-S "$host"} split -s "$session" -w "$window" -b "$anchor" -c "$dir" --split=right --ratio 50 --focus=false >/dev/null

echo "$session"

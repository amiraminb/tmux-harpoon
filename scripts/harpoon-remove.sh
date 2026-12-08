#!/usr/bin/env bash

CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$CURRENT_DIR/helpers.sh"

DATA_FILE=$(harpoon_data_file)

window_id=$(tmux display-message -p '#{window_id}')

if ! cut -d: -f2 "$DATA_FILE" | grep -qxF "$window_id"; then
    tmux display-message "harpoon: not in list"
    exit 0
fi

tmp=$(mktemp)
awk -F: -v wid="$window_id" '$2 != wid' "$DATA_FILE" > "$tmp"
mv "$tmp" "$DATA_FILE"

tmux refresh-client -S
tmux display-message "harpoon: removed"

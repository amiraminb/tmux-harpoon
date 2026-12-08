#!/usr/bin/env bash

CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$CURRENT_DIR/helpers.sh"

DATA_FILE=$(harpoon_data_file)

session=$(tmux display-message -p '#{session_name}')
window_id=$(tmux display-message -p '#{window_id}')
window_name=$(tmux display-message -p '#{window_name}')

entry="${session}:${window_id}"

if cut -d: -f2 "$DATA_FILE" | grep -qxF "$window_id"; then
    tmux display-message "harpoon: already added"
    exit 0
fi

echo "$entry" >> "$DATA_FILE"
tmux refresh-client -S
tmux display-message "harpoon: added ${window_name}"

#!/usr/bin/env bash

CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$CURRENT_DIR/helpers.sh"

DATA_FILE=$(harpoon_data_file)
SLOT="$1"

if [ -z "$SLOT" ]; then
    tmux display-message "harpoon: no slot specified"
    exit 1
fi

window_id=$(sed -n "${SLOT}p" "$DATA_FILE" | cut -d: -f2)

if [ -z "$window_id" ]; then
    tmux display-message "harpoon: slot ${SLOT} is empty"
    exit 0
fi

harpoon_jump_to_window "$window_id" || exit 0

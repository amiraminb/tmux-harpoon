#!/usr/bin/env bash

harpoon_data_file() {
    local tmux_pid
    tmux_pid=$(tmux display-message -p '#{pid}')
    local data_file="/tmp/tmux-harpoon-${tmux_pid}"
    touch "$data_file"
    echo "$data_file"
}

# Survives server restarts, unlike the per-pid data file. Entries are session:window_index
# because window ids are reassigned when tmux-resurrect recreates the windows.
harpoon_snapshot_file() {
    local dir="${XDG_STATE_HOME:-$HOME/.local/state}/tmux-harpoon"
    mkdir -p "$dir"
    echo "$dir/snapshot"
}

# Entries are session:window_id, but only window_id is trusted: sessions get renamed
# and windows move between sessions, so the target session is looked up at jump time.
harpoon_jump_to_window() {
    local window_id="$1" target_session
    target_session=$(tmux display-message -t "$window_id" -p '#{session_id}' 2>/dev/null)
    if [ -z "$target_session" ]; then
        tmux display-message "harpoon: window no longer exists"
        return 1
    fi

    tmux select-window -t "$window_id"
    if [ "$(tmux display-message -p '#{session_id}')" != "$target_session" ]; then
        tmux switch-client -t "$target_session"
    fi
    tmux refresh-client -S
}

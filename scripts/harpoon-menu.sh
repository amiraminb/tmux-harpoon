#!/usr/bin/env bash

CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$CURRENT_DIR/helpers.sh"

DATA_FILE=$(harpoon_data_file)

# State
cursor=0
cut_entry=""
last_key=""

load_entries() {
    entries=()
    if [ -f "$DATA_FILE" ]; then
        while IFS= read -r line; do
            [ -n "$line" ] && entries+=("$line")
        done < "$DATA_FILE"
    fi
}

save_entries() {
    if [ ${#entries[@]} -eq 0 ]; then
        > "$DATA_FILE"
    else
        printf '%s\n' "${entries[@]}" > "$DATA_FILE"
    fi
}

render() {
    local buf=""
    local total=${#entries[@]}

    buf+="\033[H\033[J"
    buf+="\033[1;36m  tmux-harpoon\033[0m"
    if [ -n "$cut_entry" ]; then
        buf+="  \033[33m[cut: ${cut_entry}]\033[0m"
    fi
    buf+="\n"
    buf+="\033[2m  ─────────────────────────────\033[0m\n"

    if [ "$total" -eq 0 ]; then
        buf+="\033[2m  (empty — press q to close)\033[0m\n"
        printf '%b' "$buf"
        return
    fi

    for i in "${!entries[@]}"; do
        local entry="${entries[$i]}"
        local window_id display
        window_id=$(cut -d: -f2 <<<"$entry")
        display=$(tmux display-message -t "$window_id" -p '#{session_name} (#{window_name})' 2>/dev/null)
        [ -z "$display" ] && display="[stale]"
        local slot=$((i + 1))

        if [ "$i" -eq "$cursor" ]; then
            buf+="\033[1;32m  ${slot}. ${display}\033[0m\n"
        else
            buf+="  \033[2m${slot}.\033[0m ${display}\n"
        fi
    done

    buf+="\033[2m  ─────────────────────────────\033[0m\n"
    buf+="\033[2m  1-9:jump  j/k:move  dd:cut  p/P:paste below/above  enter:jump  q:quit\033[0m\n"
    printf '%b' "$buf"
}

jump_to_entry() {
    save_entries
    harpoon_jump_to_window "$(cut -d: -f2 <<<"${entries[$cursor]}")"
}

clamp_cursor() {
    local total=${#entries[@]}
    if [ "$total" -eq 0 ]; then
        cursor=0
    elif [ "$cursor" -ge "$total" ]; then
        cursor=$((total - 1))
    elif [ "$cursor" -lt 0 ]; then
        cursor=0
    fi
}

load_entries
clamp_cursor

# Hide cursor, enable alternate screen
printf "\033[?25l"
trap 'printf "\033[?25h"; save_entries' EXIT

render

while true; do
    read -rsn1 key

    # Handle escape sequences (arrow keys)
    if [ "$key" = $'\x1b' ]; then
        read -rsn2 -t 0.01 seq
        case "$seq" in
            '[A') key="k" ;;  # Up arrow
            '[B') key="j" ;;  # Down arrow
            *)    # Bare escape = quit
                break
                ;;
        esac
    fi

    if [[ "$key" == [1-9] ]]; then
        last_key=""
        if [ "$key" -le ${#entries[@]} ]; then
            cursor=$((key - 1))
            jump_to_entry
            break
        fi
        continue
    fi

    case "$key" in
        j)
            last_key=""
            if [ ${#entries[@]} -gt 0 ]; then
                cursor=$(( (cursor + 1) % ${#entries[@]} ))
            fi
            ;;
        k)
            last_key=""
            if [ ${#entries[@]} -gt 0 ]; then
                cursor=$(( (cursor - 1 + ${#entries[@]}) % ${#entries[@]} ))
            fi
            ;;
        d)
            if [ "$last_key" = "d" ]; then
                # dd: cut the entry
                last_key=""
                if [ ${#entries[@]} -gt 0 ]; then
                    cut_entry="${entries[$cursor]}"
                    unset 'entries[cursor]'
                    entries=("${entries[@]}")  # reindex
                    clamp_cursor
                    save_entries
                fi
            else
                last_key="d"
            fi
            ;;
        p|P)
            last_key=""
            if [ -n "$cut_entry" ]; then
                new_entries=()
                if [ ${#entries[@]} -eq 0 ]; then
                    new_entries=("$cut_entry")
                    cursor=0
                elif [ "$key" = "P" ]; then
                    for i in "${!entries[@]}"; do
                        if [ "$i" -eq "$cursor" ]; then
                            new_entries+=("$cut_entry")
                        fi
                        new_entries+=("${entries[$i]}")
                    done
                else
                    for i in "${!entries[@]}"; do
                        new_entries+=("${entries[$i]}")
                        if [ "$i" -eq "$cursor" ]; then
                            new_entries+=("$cut_entry")
                        fi
                    done
                    cursor=$((cursor + 1))
                fi
                entries=("${new_entries[@]}")
                cut_entry=""
                save_entries
            fi
            ;;
        "")
            # Enter key
            last_key=""
            if [ ${#entries[@]} -gt 0 ]; then
                jump_to_entry
                break
            fi
            ;;
        q)
            last_key=""
            break
            ;;
        *)
            last_key=""
            ;;
    esac

    render
done

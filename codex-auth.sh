#!/usr/bin/env bash
# codex-auth — manage multiple Codex auth profiles
# Profiles are stored as ~/.codex/auth.json.<slot>
# Usage:
#   codex-auth <slot>     Switch to ~/.codex/auth.json.<slot>
#   codex-auth list       List available slots
#   codex-auth current    Show which slot matches auth.json
#   codex-auth next       Switch to the next slot in numeric order
#   codex-auth save       Save current auth.json as a new slot
#   codex-auth delete     Delete a slot (prompts if active)

set -euo pipefail

auth_dir="$HOME/.codex"
current_auth="$auth_dir/auth.json"

# Collect existing slots
collect_slots() {
    local had_nullglob=0
    shopt -q nullglob && had_nullglob=1
    shopt -s nullglob
    profiles=("$auth_dir"/auth.json.[0-9]*)
    [[ $had_nullglob -eq 1 ]] || shopt -u nullglob
    slots=()
    for p in "${profiles[@]}"; do
        slots+=("${p##*.}")
    done
    if [[ ${#slots[@]} -gt 0 ]]; then
        mapfile -t slots < <(printf '%s\n' "${slots[@]}" | sort -V)
    fi
}

# Get the current active slot number (by comparing files)
get_current_slot() {
    for p in "$auth_dir"/auth.json.[0-9]*; do
        if [[ -f "$p" ]] && cmp -s "$current_auth" "$p"; then
            echo "${p##*.}"
            return 0
        fi
    done
    return 1
}

# Find the next unused slot number
next_available_slot() {
    local max=0
    for s in "${slots[@]}"; do
        [[ $s -gt $max ]] && max=$s
    done
    echo $((max + 1))
}

do_switch() {
    local target="$1"
    local profile="$auth_dir/auth.json.$target"

    if [[ ! -f "$profile" ]]; then
        echo "Profile not found: $profile"
        return 1
    fi

    if [[ -f "$current_auth" ]]; then
        cp "$current_auth" "$auth_dir/auth.json.bak"
    fi
    cp "$profile" "$current_auth"
    chmod 600 "$current_auth" 2>/dev/null || true
    echo "Switched Codex auth to slot $target"
}

do_list() {
    if [[ ${#slots[@]} -eq 0 ]]; then
        echo "No auth profiles found under $auth_dir"
        return 1
    fi

    local cur=""
    cur=$(get_current_slot 2>/dev/null) || true

    for s in "${slots[@]}"; do
        if [[ "$s" == "$cur" ]]; then
            echo "$s  (active)"
        else
            echo "$s"
        fi
    done
}

do_current() {
    local cur
    if cur=$(get_current_slot); then
        echo "Current slot: $cur"
    else
        echo "auth.json does not match any numbered profile in $auth_dir"
        return 1
    fi
}

do_next() {
    if [[ ${#slots[@]} -eq 0 ]]; then
        echo "No auth profiles found under $auth_dir"
        return 1
    fi

    local cur=""
    cur=$(get_current_slot 2>/dev/null) || true

    local next_slot="${slots[0]}"
    if [[ -n "$cur" ]]; then
        for ((i = 0; i < ${#slots[@]}; i++)); do
            if [[ "${slots[i]}" == "$cur" ]]; then
                next_slot="${slots[(i + 1) % ${#slots[@]}]}"
                break
            fi
        done
    fi

    do_switch "$next_slot"
}

do_save() {
    if [[ ! -f "$current_auth" ]]; then
        echo "No auth.json found at $current_auth"
        return 1
    fi

    local new_slot
    new_slot=$(next_available_slot)
    cp "$current_auth" "$auth_dir/auth.json.$new_slot"
    chmod 600 "$auth_dir/auth.json.$new_slot" 2>/dev/null || true
    echo "Saved current auth as slot $new_slot"
}

do_delete() {
    local target="${1:-}"
    if [[ -z "$target" ]]; then
        echo "Usage: codex-auth delete <slot>"
        return 1
    fi

    local profile="$auth_dir/auth.json.$target"

    if [[ ! -f "$profile" ]]; then
        echo "Profile not found: $profile"
        return 1
    fi

    local cur=""
    cur=$(get_current_slot 2>/dev/null) || true
    if [[ "$target" == "$cur" ]]; then
        echo "Warning: slot $target is the currently active profile."
        read -r -p "Delete anyway? [y/N] " confirm
        if [[ ! "$confirm" =~ ^[yY] ]]; then
            echo "Aborted."
            return 0
        fi
    else
        read -r -p "Delete slot $target? [y/N] " confirm
        if [[ ! "$confirm" =~ ^[yY] ]]; then
            echo "Aborted."
            return 0
        fi
    fi

    rm "$profile"
    echo "Deleted slot $target"
}

# --- main ---
collect_slots

case "${1:-}" in
    "" | -h | --help)
        cat <<'EOF'
Usage:
  codex-auth <slot>     Switch to ~/.codex/auth.json.<slot>
  codex-auth list       List available slots
  codex-auth current    Show which slot matches auth.json
  codex-auth next       Switch to the next slot in numeric order
  codex-auth save       Save current auth.json as a new slot
  codex-auth delete <n> Delete a numbered slot
EOF
        ;;
    list)
        do_list
        ;;
    current)
        do_current
        ;;
    next)
        do_next
        ;;
    save)
        do_save
        ;;
    delete)
        shift
        do_delete "$@"
        ;;
    *)
        do_switch "$1"
        ;;
esac

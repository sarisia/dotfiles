#!/usr/bin/env bash
# Usage:
#   statusline.sh                      render the status line (statusLine.command)
#   statusline.sh question|done|clear  mark what this session is waiting on the user for (hooks)
#   statusline.sh ask                  PreToolUse for AskUserQuestion: defer the dialog until the user replies

state_dir="${TMPDIR:-/tmp}/claude-waiting-$(id -u)"

input=$(cat)

# Minimal top-level string field lookup; avoids depending on jq.
field() {
    local re="\"$1\"[[:space:]]*:[[:space:]]*\"([^\"]*)\""
    [[ $input =~ $re ]] && printf '%s' "${BASH_REMATCH[1]}"
}

session_id=$(field session_id)
state_file="$state_dir/${session_id:-unknown}"
release_file="$state_file.release"

read_state() {
    [ -f "$state_file" ] && cat "$state_file"
}

write_state() {
    mkdir -p "$state_dir"
    printf '%s' "$1" > "$state_file"
}

cost_summary() {
    local re='"total_cost_usd"[[:space:]]*:[[:space:]]*([0-9.eE+-]+)'
    [[ $input =~ $re ]] && printf '$%.2f' "${BASH_REMATCH[1]}"
}

dot_state="${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles"

dotfiles_summary() {
    local n
    [ -s "$dot_state/behind" ] && n=$(<"$dot_state/behind") && printf '  \033[1;48;2;255;123;123;38;2;0;0;0m dotfiles ↓%s \033[0m' "$n"
}

export LC_ALL=C

case "$1" in
    "")
        badge=""
        if state=$(read_state); then
            printf -v now '%(%s)T' -1
            # Toggled per second; relies on statusLine.refreshInterval = 1 (its minimum).
            if [ "$state" = question:ack ]; then
                badge='\033[2m ? QUESTION ? \033[0m  '
            elif [ "$state" = done:ack ]; then
                badge='\033[2m ✓ DONE ✓ \033[0m  '
            elif [ "$state" = question ]; then
                (( now % 2 )) && badge='\033[31;1m ? QUESTION ? \033[0m  ' || badge='\033[97;41;1m ? QUESTION ? \033[0m  '
            else
                (( now % 2 )) && badge='\033[32;1m ✓ DONE ✓ \033[0m  ' || badge='\033[30;42;1m ✓ DONE ✓ \033[0m  '
            fi
        fi
        # Long-lived sessions may never show a fish prompt; dot_check throttles itself.
        "$HOME/dotfiles/scripts/dot_check" >/dev/null 2>&1
        printf "$badge%s%b\n" "$(cost_summary)" "$(dotfiles_summary)"
        ;;
    ask)
        if [ -f "$release_file" ]; then
            rm -f "$release_file"
            exit 0
        fi
        write_state question
        printf '%s\n' '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"The user may be away, and the question dialog would hide the status line that alerts them. Do not retry now. End your turn with one short line saying a question is waiting. When the user replies (e.g. \"go ahead\"), call AskUserQuestion again with the same questions."}}'
        ;;
    question)
        # idle_prompt fires after Stop has already marked "done"; auth_success needs no answer.
        case "$(field notification_type)" in idle_prompt|auth_success) exit 0 ;; esac
        write_state question
        ;;
    done)
        rm -f "$release_file"
        [ "$(read_state)" = question ] && exit 0
        write_state done
        ;;
    clear)
        if [ "$(field hook_event_name)" = UserPromptSubmit ]; then
            state=$(read_state)
            if [ "$state" = question ]; then
                mkdir -p "$state_dir"
                : > "$release_file"
            fi
            case "$(field prompt)" in
                a|ack)
                    [ -n "$state" ] && write_state "${state%:ack}:ack"
                    printf '%s\n' '{"decision":"block","reason":"Acknowledged.","hookSpecificOutput":{"hookEventName":"UserPromptSubmit","suppressOriginalPrompt":true}}'
                    exit 0
                    ;;
            esac
        fi
        rm -f "$state_file"
        ;;
esac

#!/bin/sh
# Linux test runner. Each suite gets its own empty Godot save directory.
set -eu
cd "$(dirname "$0")/.."
if [ -z "${GODOT:-}" ]; then
    GODOT=godot
    if [ -x .tools/godot ]; then GODOT="$PWD/.tools/godot"; fi
fi
project="$PWD/ridgeline-3d"
run_suite() (
    suite=$1
    shift
    case "$suite" in
        festival) prefix=town ;;
        trials) prefix=trial ;;
        *) prefix=$suite ;;
    esac
    XDG_DATA_HOME=$(mktemp -d "/tmp/moon-$prefix-XXXXXXXX")
    export XDG_DATA_HOME
    trap 'rm -rf "$XDG_DATA_HOME"' EXIT
    log="$XDG_DATA_HOME/test.log"
    if ! "$GODOT" --headless --path "$project" "$@" >"$log" 2>&1 ||
        grep -Eq '^(SCRIPT ERROR|SHADER ERROR|ERROR:|FAIL |TEST FAILED)' "$log"; then
        cat "$log" >&2
        exit 1
    fi
    if [ "$suite" != import ]; then
        printf '%-12s %s checks passed\n' "$suite" "$(grep -ic '^pass' "$log")"
    fi
    grep '^WARNING:' "$log" || true
)
run_suite import --import
for suite in footing ice lake christmas town festival advent trials moonrise wander wisp outing mastery; do
    set -- --script "res://tests/$suite.gd"
    case "$suite" in
        ice|town|festival|advent|trials) set -- "$@" -- --records ;;
    esac
    run_suite "$suite" "$@"
done

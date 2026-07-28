# shellcheck shell=bash
# Shared helpers for path-guard. Sourced by the CLI, the test runner and
# the .profile fragment; relies on bash builtins plus tr.

pg_split_path() {
    # Emit one entry per line so callers can loop without word splitting.
    printf '%s\n' "${1:-}" | tr ':' '\n'
}

pg_dedupe_path() {
    # Keep the first occurrence of each entry and drop empty segments.
    local entry out=""
    local -A seen=()
    while IFS= read -r entry; do
        [ -n "$entry" ] || continue
        if [ -n "${seen[$entry]+set}" ]; then
            continue
        fi
        seen[$entry]=1
        if [ -z "$out" ]; then
            out=$entry
        else
            out="$out:$entry"
        fi
    done < <(pg_split_path "${1:-}")
    printf '%s' "$out"
}

pg_duplicates() {
    # List entries seen more than once, in order of first appearance.
    local entry
    local -A count=()
    while IFS= read -r entry; do
        [ -n "$entry" ] || continue
        count[$entry]=$(( ${count[$entry]:-0} + 1 ))
        if [ "${count[$entry]}" -eq 2 ]; then
            printf '%s\n' "$entry"
        fi
    done < <(pg_split_path "${1:-}")
}

pg_missing() {
    # Print entries that are not directories. The second argument is a
    # colon separated list of prefixes that should never be reported.
    local entry prefix skip
    local allow_raw=${2:-}
    local -a allow=()
    if [ -n "$allow_raw" ]; then
        IFS=':' read -r -a allow <<< "$allow_raw"
    fi
    while IFS= read -r entry; do
        [ -n "$entry" ] || continue
        skip=0
        for prefix in ${allow[@]+"${allow[@]}"}; do
            case $entry in
                "$prefix"*) skip=1 ;;
            esac
        done
        [ "$skip" -eq 1 ] && continue
        [ -d "$entry" ] || printf '%s\n' "$entry"
    done < <(pg_split_path "$(pg_dedupe_path "${1:-}")")
}

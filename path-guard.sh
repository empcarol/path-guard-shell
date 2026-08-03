#!/usr/bin/env bash
# path-guard: dedupe PATH entries and report directories that do not exist.
set -u

PG_VERSION="0.3.0"
PG_SELF_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=lib/path_guard.sh
. "$PG_SELF_DIR/lib/path_guard.sh"

usage() {
    cat <<'EOF'
usage: path-guard.sh [--check|--fix] [--allow PREFIX] [--quiet]

  --check        report duplicate and missing entries (default)
  --fix          print the deduplicated PATH on stdout
  --allow PFX    never warn about entries that start with PFX (repeatable)
  --quiet        hide the duplicate summary but keep missing warnings
  -h, --help     show this text
  -V, --version  print the version

exit codes: 0 clean, 1 missing directories found, 64 usage error
EOF
}

run_check() {
    local quiet=$1
    shift
    local allow_csv="" prefix entry missing=0
    if [ $# -gt 0 ]; then
        for prefix in "$@"; do
            allow_csv=${allow_csv:+$allow_csv:}$prefix
        done
    fi

    if [ "$quiet" -eq 0 ]; then
        while IFS= read -r entry; do
            [ -n "$entry" ] && printf 'duplicate: %s\n' "$entry"
        done < <(pg_duplicates "$PATH")
    fi

    while IFS= read -r entry; do
        [ -n "$entry" ] || continue
        case $entry in
            *'$'*)
                printf 'unexpanded: %s\n' "$entry" >&2
                missing=$((missing + 1))
                ;;
            *)
                printf 'missing: %s\n' "$entry" >&2
                missing=$((missing + 1))
                ;;
        esac
    done < <(pg_missing "$PATH" "$allow_csv")

    if [ "$missing" -eq 0 ]; then
        return 0
    fi
    return 1
}

main() {
    local mode="check" quiet=0
    local -a allow=()
    while [ $# -gt 0 ]; do
        case $1 in
            --check) mode="check" ;;
            --fix) mode="fix" ;;
            --quiet) quiet=1 ;;
            --allow)
                shift
                if [ $# -eq 0 ]; then
                    printf 'path-guard: --allow needs a prefix\n' >&2
                    return 64
                fi
                allow+=("$1")
                ;;
            -h|--help) usage; return 0 ;;
            -V|--version) printf 'path-guard %s\n' "$PG_VERSION"; return 0 ;;
            *)
                printf 'path-guard: unknown option %s\n' "$1" >&2
                usage >&2
                return 64
                ;;
        esac
        shift
    done

    if [ "$mode" = "fix" ]; then
        pg_dedupe_path "$PATH"
        printf '\n'
        return 0
    fi

    run_check "$quiet" ${allow[@]+"${allow[@]}"}
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    main "$@"
    exit $?
fi

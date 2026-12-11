#!/usr/bin/env bash
# Unit tests for the PATH guard helpers. Run with: bash tests/run_tests.sh
set -u

HERE=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=../lib/path_guard.sh
. "$HERE/../lib/path_guard.sh"

failures=0
checks=0

check_equal() {
    local label=$1 want=$2 got=$3
    checks=$((checks + 1))
    if [ "$want" = "$got" ]; then
        return 0
    fi
    failures=$((failures + 1))
    printf 'not ok: %s\n  want: %s\n  got:  %s\n' "$label" "$want" "$got" >&2
}

check_status() {
    local label=$1 want=$2 got=$3
    checks=$((checks + 1))
    if [ "$want" -eq "$got" ]; then
        return 0
    fi
    failures=$((failures + 1))
    printf 'not ok: %s (want status %s, got %s)\n' "$label" "$want" "$got" >&2
}

check_equal "dedupe keeps first order" "/usr/bin:/bin" "$(pg_dedupe_path '/usr/bin:/bin:/usr/bin')"
check_equal "dedupe drops empty segments" "/a:/b" "$(pg_dedupe_path ':/a::/b:')"
check_equal "dedupe leaves a single entry" "/only" "$(pg_dedupe_path '/only')"
check_equal "duplicates listed once" "/usr/bin" "$(pg_duplicates '/usr/bin:/bin:/usr/bin:/usr/bin')"
check_equal "no duplicates reported" "" "$(pg_duplicates '/a:/b')"
check_equal "order preserved after dedupe" "/c:/a:/b" "$(pg_dedupe_path '/c:/a:/b:/a')"
check_equal "trailing slash stays distinct" "/opt/x:/opt/x/" "$(pg_dedupe_path '/opt/x:/opt/x/:/opt/x')"

tmp=$(mktemp -d)
mkdir -p "$tmp/real"
check_equal "missing dirs reported" "$tmp/gone" "$(pg_missing "$tmp/real:$tmp/gone" "")"
check_equal "allow prefix hides entry" "" "$(pg_missing "$tmp/real:$tmp/gone" "$tmp/gone")"
check_equal "duplicates ignored while scanning" "" "$(pg_missing "$tmp/real:$tmp/real" "")"
rm -rf "$tmp"

cli_status=0
fix_output=$(PATH="/usr/bin:/bin:/usr/bin" bash "$HERE/../path-guard.sh" --fix)
check_equal "cli fix output" "/usr/bin:/bin" "$fix_output"
PATH="/usr/bin:/bin" bash "$HERE/../path-guard.sh" --check >/dev/null 2>&1 || cli_status=$?
check_status "cli check clean tree" 0 "$cli_status"

printf '%s checks, %s failures\n' "$checks" "$failures"
[ "$failures" -eq 0 ]

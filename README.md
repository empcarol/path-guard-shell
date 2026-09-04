# path-guard-shell

A small bash guard for `PATH` hygiene. Duplicate entries accumulate when
shell fragments, package managers and containers each prepend a directory;
the resulting list is hard to audit and occasionally shadows the wrong
binary. This repository deduplicates the list, reports directories that no
longer exist, and ships a `.profile` fragment that does both at login time.

## Behaviour

- First occurrence wins: order is preserved and later duplicates are dropped.
- Empty segments (`::`) are removed instead of being read as the current directory.
- Missing directories are reported on stderr; the exit status is 1 when any are found.
- Entries containing an unexpanded `$` are reported separately, since the shell never resolved them.
- Prefixes passed with `--allow` are exempt from warnings, which suits toolchain shims that appear late.
- `--fix` prints the cleaned list and never mutates the environment on its own.

## Usage

    git clone https://github.com/empcarol/path-guard-shell
    ./path-guard.sh --check
    duplicate: /usr/local/bin
    missing: /opt/toolchain/bin

    export PATH=$(./path-guard.sh --fix)

Login integration: copy `profile/path-guard.sh` into `~/.profile` after the
other `PATH` edits, or source it directly.

## Caveats

- Bash 4 or newer is required because the helpers use associative arrays.
- Symlinked directories are compared as strings, so `/opt/x` and `/opt/x/` count as different entries.
- The guard only reads the current process environment; it does not edit shell startup files.

## Tests

    bash tests/run_tests.sh

# shellcheck shell=bash
# Drop-in fragment for ~/.profile. Keep it after the other PATH edits so
# every earlier export is already applied.
: "${PATH_GUARD_HOME:=$HOME/.local/share/path-guard}"
if [ -r "$PATH_GUARD_HOME/lib/path_guard.sh" ]; then
    . "$PATH_GUARD_HOME/lib/path_guard.sh"
    PATH=$(pg_dedupe_path "$PATH")
    export PATH
fi

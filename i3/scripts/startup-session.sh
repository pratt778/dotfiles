#!/usr/bin/env bash
# Login dispatcher for optional saved desktop sessions.
#
#   saved session waiting -> rebuild it (session-restore.sh) and skip the
#                            default startup apps
#   nothing saved         -> start with no apps so memory stays available
#
# i3 config runs this once per login (see the exec lines in ~/.config/i3/config).
set -uo pipefail

STATE="${I3_SESSION_STATE:-$HOME/.local/state/i3-session}"

if [ -e "$STATE/pending" ]; then
    exec "$HOME/.config/i3/scripts/session-restore.sh"
fi


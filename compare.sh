#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p .build
clang -O2 -Wall -Wextra Tools/compare.c -o .build/compare
if [ "$#" -lt 2 ]; then
    duration="${1:-45}"
    set -- "$duration"
    while IFS= read -r pid; do
        set -- "$@" "$pid"
    done < <(pgrep -x 'TrackFlow|Multitouch' || true)
fi
exec .build/compare "$@"

#!/usr/bin/env sh
# termfilechooser wrapper for Yazi 26.9.1.
# Converts search:// and fd:// virtual URLs in the output file to local paths.
multiple="$1"
directory="$2"
save="$3"
path="$4"
out="$5"
debug="$6"

shift 6
set -e

if [ "$debug" = 1 ]; then
    set -x
fi

cmd="yazi"

run_command() {
    if [ "$save" = "1" ]; then
        set -- "$@" $cmd --chooser-file="$out" "$path"
    elif [ "$directory" = "1" ]; then
        set -- "$@" $cmd --chooser-file="$out" --cwd-file="$out".1 "$path"
    elif [ "$multiple" = "1" ]; then
        set -- "$@" $cmd --chooser-file="$out" "$path"
    else
        set -- "$@" $cmd --chooser-file="$out" "$path"
    fi
    "$@"
}

normalize_urls() {
    f="$1"
    [ -s "$f" ] || return 0
    /usr/bin/python3 - "$f" <<'PY'
import os, sys, tempfile, urllib.parse
path = sys.argv[1]
with open(path, 'r', encoding='utf-8') as fh:
    lines = fh.read().splitlines()

result = []
for line in lines:
    if line.startswith(('search://', 'fd://')):
        rest = line.split('://', 1)[1]
        if '//' in rest:
            local = rest.rsplit('//', 1)[1]
            result.append('/' + urllib.parse.unquote(local))
            continue
    result.append(line)

d = os.path.dirname(path) or '.'
fd, tmp = tempfile.mkstemp(prefix='.yazi-path-', dir=d)
with os.fdopen(fd, 'w', encoding='utf-8') as fh:
    fh.write('\n'.join(result))
os.replace(tmp, path)
PY
}

run_command "$@"

if [ "$directory" = "1" ]; then
    if [ ! -s "$out" ] && [ -s "$out".1 ]; then
        cat "$out".1 > "$out"
        rm "$out".1
    else
        rm "$out".1
    fi
fi

normalize_urls "$out"

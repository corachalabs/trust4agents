#!/bin/sh
# Exercise the installed binary outside the source tree.
set -eu

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
trap 'exit 1' HUP INT TERM
root="$tmp/isolated install"
cargo install --frozen --path . --root "$root" --no-track

mkdir "$tmp/expected" "$tmp/home" "$tmp/empty"
printf '%s\n' 'keep this file' > "$tmp/expected/.sentinel"
cp -R "$tmp/expected" "$tmp/working directory"

(
    cd "$tmp/working directory"
    export HOME="$tmp/home"
    "$root/bin/t4a" --help > "$tmp/help"
    grep -q 'Trust4Agents' "$tmp/help"
    "$root/bin/t4a" --version > "$tmp/version"
    grep -q '^t4a ' "$tmp/version"

    status=0
    "$root/bin/t4a" --unknown > "$tmp/out" 2> "$tmp/err" || status=$?
    test "$status" -eq 2
    test ! -s "$tmp/out"
    grep -q 't4a --help' "$tmp/err"
)

diff -r "$tmp/expected" "$tmp/working directory"
diff -r "$tmp/empty" "$tmp/home"

#!/bin/sh
# Acquisition only. Never called by the offline build.
set -eu
cd "$(dirname "$0")/.."
dest=toolchain/${1-}
case "${1-}" in
    puppy) repo=Niron-Puppy;;
    cc) repo=Niron-CC;;
    spark) repo=Niron-Spark; dest=boot/spark;;
    *) echo "usage: sh scripts/prepare-source.sh puppy|cc|spark" >&2; exit 2;;
esac
pin=$(cat "$dest.rev")
case "$pin" in *[!0-9a-f]*|'') exit 2;; esac
[ "${#pin}" = 64 ] || exit 2
if [ ! -e "$dest" ]; then
    git clone --no-checkout "https://github.com/luwn-dev/$repo.git" "$dest"
    git -C "$dest" checkout --detach "$pin"
fi
[ -d "$dest/.git" ] && [ "$(git -C "$dest" rev-parse HEAD)" = "$pin" ] &&
    changes=$(git -C "$dest" status --porcelain --untracked-files=all) &&
    [ -z "$changes" ] || {
    echo "Expected clean $repo $pin at $dest. Preserve local changes and move it aside before retrying." >&2
    exit 1
}
echo "$repo $pin"

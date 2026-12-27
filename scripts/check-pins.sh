#!/bin/sh
# Developer audit only. Requires prepared Git checkouts.
set -eu
cd "$(dirname "$0")/.."
pin() {
    git -C "$1" rev-parse --verify "HEAD:$2"
}
genesis=$(pin . upstream/genesis)
puppy=$(cat toolchain/puppy.rev)
[ "$(git -C upstream/genesis rev-parse HEAD)" = "$genesis" ]
[ "$(git -C toolchain/sdo rev-parse HEAD)" = "$(pin . toolchain/sdo)" ]
[ "$(git -C toolchain/cc rev-parse HEAD)" = "$(cat toolchain/cc.rev)" ]
[ "$(git -C toolchain/puppy rev-parse HEAD)" = "$puppy" ]
[ "$(pin toolchain/sdo upstream/genesis)" = "$genesis" ]
[ "$(pin toolchain/cc bootstrap/puppy)" = "$puppy" ]
echo "SDO and Bootstrap agree on Genesis $genesis"
echo "NironCC and Bootstrap agree on Puppy $puppy"
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
git -C upstream/genesis archive "$genesis" > "$d/genesis.tar"
mkdir "$d/source"
tar xf "$d/genesis.tar" -C "$d/source"
diff -qr "$d/source" toolchain/puppy/vendor/genesis
echo 'Puppy offline snapshot matches the pinned Genesis source'

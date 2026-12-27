#!/bin/sh
# Local integration tests only. Python materializes the two starting seeds.
set -eu
cd "$(dirname "$0")/.."
d=$(mktemp -d)
d=$(cd "$d" && pwd)
trap 'rm -rf "$d"' EXIT
seed() {
    python3 -c 'from pathlib import Path
import sys
data = bytes.fromhex(Path(sys.argv[1]).read_text())
if len(data) != int(sys.argv[3]): sys.exit("unexpected seed size")
Path(sys.argv[2]).write_bytes(data)' "$1" "$2" "$3"
    chmod +x "$2"
}
seed vendor/genesis/genesis/seed/x86_64-linux.hex "$d/g0" 250
sh scripts/bootstrap.sh "$d/g0" "$d/out"
(cd "$d/out" && sha256sum -c SHA256SUMS)
(
    cd toolchain/sdo
    "$d/g0" < examples/direct42-x64.ir.hex > "$d/expr"
    printf '\000\000\000\001\000\000\000\000' > "$d/budget"
    printf '\001\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\001\000\000\000\000\000\000\000\000' > "$d/sections"
    sh crystal/binder/compile.sh ir x "$d/g0" "$d/expr" "$d/budget" "$d/sections" "$d/app"
    rc=0
    "$d/app" || rc=$?
    [ "$rc" = 42 ]
    echo "SDO exit 42"
)
(
    cd toolchain/puppy
    seed bootstrap/g0.hex "$d/puppy-g0" 220
    sh scripts/native-core.sh "$d/puppy-g0" "$d/native"
    cmp "$d/native/core-b" "$d/native/core-c"
    cmp "$d/native/core-c" "$d/native/core-d"
    sha256sum "$d/native"/core-[bcd]
)

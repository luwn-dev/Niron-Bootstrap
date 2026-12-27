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
seed toolchain/puppy/bootstrap/g0.hex "$d/puppy-g0" 220
python3 scripts/check-seeds.py "$d/puppy-g0" > "$d/seed-report"
cat "$d/seed-report"
if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
    cat "$d/seed-report" >> "$GITHUB_STEP_SUMMARY"
fi
sh toolchain/puppy/scripts/bootstrap.sh "$d/puppy-g0" "$d/current"
(cd "$d/current" && sha256sum -c SHA256SUMS)
seed vendor/genesis/genesis/seed/x86_64-linux.hex "$d/g0" 250
sh scripts/bootstrap.sh "$d/g0" "$d/out"
(cd "$d/out" && sha256sum -c SHA256SUMS)
(
    for tool in nas nice-producer nice-indexed nice-sort nice-layout nice-link linked-42; do
        cmp "$d/current/$tool" "$d/out/$tool"
        echo "Identical with Puppy and legacy G0: $tool"
    done
)
(
    cd toolchain/sdo
    "$d/puppy-g0" < examples/direct42-x64.ir.hex > "$d/expr"
    printf '\000\000\000\001\000\000\000\000' > "$d/budget"
    printf '\001\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\001\000\000\000\000\000\000\000\000' > "$d/sections"
    sh crystal/binder/compile.sh ir x "$d/puppy-g0" "$d/expr" "$d/budget" "$d/sections" "$d/app"
    rc=0
    "$d/app" || rc=$?
    [ "$rc" = 42 ]
    echo "SDO exit 42"
)
(
    cd toolchain/puppy
    sh scripts/native-core.sh "$d/puppy-g0" "$d/native"
    cmp "$d/native/core-b" "$d/native/core-c"
    cmp "$d/native/core-c" "$d/native/core-d"
    sha256sum "$d/native"/core-[bcd]
)
"$d/native/core-d" -o "$d/nironcc" toolchain/cc/src/nironcc.c
printf 'int main(void) { return (2+5)*6; }' | "$d/nironcc" > "$d/example"
chmod +x "$d/example"
rc=0
"$d/example" || rc=$?
[ "$rc" = 42 ]
echo 'NironCC native example exit 42'
for probe in probe array; do
    "$d/nironcc" < "toolchain/cc/tests/$probe.c" > "$d/$probe"
    chmod +x "$d/$probe"
    rc=0
    "$d/$probe" || rc=$?
    [ "$rc" = 42 ]
    echo "NironCC native $probe.c exit 42"
done
manifest="$PWD/toolchain/cc.sha256"
(cd "$d" && sha256sum -c "$manifest")

"""Integration audit of decoded images. Never execute foreign binaries here."""
from hashlib import sha256
from pathlib import Path
import subprocess as sp
import sys

repo = Path(__file__).resolve().parents[1]
src = repo/'toolchain/puppy/bootstrap'
report = ['| Puppy G0 | Bytes | SHA-256 |','| --- | ---: | --- |']
remaining = {p.name for p in src.glob("g0*.hex")}
for line in (repo/'toolchain/seeds.lock').read_text().splitlines():
    name, size, expected = line.split()
    if name not in remaining:
        raise SystemExit('Missing or repeated G0 profile: '+name)
    remaining.remove(name)
    data = (src/name).read_bytes()
    image = sp.check_output([sys.argv[1]],input=data,timeout=10)
    if (image != bytes.fromhex(data.decode('ascii')) or len(image) != int(size)
            or sha256(image).hexdigest() != expected):
        raise SystemExit('Review G0 image change: '+name)
    report.append(f'| {name} | {size} | `{expected}` |')
if remaining:
    raise SystemExit('Unpinned G0 profiles: '+str(sorted(remaining)))
print('\n'.join(report))

#!/usr/bin/env python3
"""Did every device play the same party? python3 tools/online.py host.log guest.log ...
Each log has STEP lines: which game, which moment, what stage, and one number that sums up where everybody was."""
import re, sys
from pathlib import Path

logs = {Path(f).stem: Path(f).read_text(errors="replace") for f in sys.argv[1:]}
seen = {k: {(a, int(b)): (s, c) for a, b, s, c in re.findall(r"STEP (\S+) (\d+) (\w+) (-?\d+)", t)} for k, t in logs.items()}
host = next(k for k in seen if k.startswith("host"))
bad = 0
for k, t in logs.items():
    both = [x for x in seen[k] if x in seen[host]]
    off = [x for x in both if seen[k][x] != seen[host][x]]
    faults = re.findall(r"SCRIPT ERROR.*|ONLINE out of step.*", t)
    stages = sorted({s for s, _ in seen[k].values()})
    ok = (k == host or len(both) >= 20) and not off and not faults
    bad += not ok
    print("PASS" if ok else "FAIL", f"{k}: {len(both)} moments shared with the host, {len(off)} different, {len({a for a, _ in both})} games and lobbies, {stages}", *faults[:3], *[x for x in off[:3]], sep=" | ")
print("ONLINE FAILED" if bad or len(logs) < 2 else "ONLINE GOOD")
sys.exit(bool(bad) or len(logs) < 2)

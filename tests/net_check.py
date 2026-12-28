"""Compares what all copies of tests/net.sh saw."""
import json, re, sys
folder, n = sys.argv[1], int(sys.argv[2]); logs = {i: open(f"{folder}/{i}.log", errors="replace").read() for i in range(1, n + 1)}; bad = []
def one(i, pat): m = re.findall(pat, logs[i]); return m[-1] if m else None
seeds = {i: one(i, r"role \w+ (seed \d+ first .*)") for i in logs}
if len(set(seeds.values())) != 1 or None in seeds.values(): bad.append(f"not the same shop everywhere: {seeds}")
wins = {i: one(i, r"round 1 done, winner (\w+)") for i in logs}
if len(set(wins.values())) != 1 or None in wins.values(): bad.append(f"not the same end everywhere: {wins}")
points = {}
for i in logs:
    p = one(i, r"points (\{.*\})"); points[i] = sorted((m["name"], m["points"], m["color"]) for m in json.loads(p).values()) if p else None
if any(points[i] != points[1] for i in logs): bad.append(f"not the same points: {points}")
if points[1] and (len(points[1]) != n or len({c for _, _, c in points[1]}) != n): bad.append(f"names or colours wrong: {points[1]}")
places = {i: json.loads(one(i, r"places (\{.*\})") or "{}") for i in logs}; worst = 0
for i in logs:
    for who, p in places[1].items():
        q = places[i].get(who)
        if not q: bad.append(f"copy {i} does not see {who}"); continue
        if p[4]: worst = max(worst, max(abs(a - b) for a, b in zip(p[:3], q[:3])))
        if p[3] != q[3] or p[5] != q[5]: bad.append(f"copy {i} sees {who} as {q[3:]}, the host as {p[3:]}")
if worst > .05: bad.append(f"a locked hider is not in the same place everywhere: {worst}")
for i in logs:
    if "SCRIPT ERROR" in logs[i] or "handle_crash" in logs[i]: bad.append(f"copy {i}: " + re.search(r"(SCRIPT ERROR.*|handle_crash.*)\n.*", logs[i]).group(0))
print("RESULT net:", "FAILED " + "; ".join(bad) if bad else f"OK   ({n} copies, {seeds[1]}, winner {wins[1]}, locked hiders within {worst:.3f} units, points {[(a, b) for a, b, _ in points[1]]})", "logs in", folder); sys.exit(bool(bad))

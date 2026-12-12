"""Tabulates a tests_sweep_<mode>.jsonl file from sweep_tests.mjs.

Usage: python3 summarize_tests.py [tests_sweep_<mode>.jsonl]  (default: plain)

A run's race result is trusted only when the interpreter ran it cleanly and
every lane's result matched the test's @expects value. Prints the outcome
counts, every race site (trusted or not), and the most common failures.
"""
import collections
import json
import sys

path = sys.argv[1] if len(sys.argv) > 1 else "tests_sweep_plain.jsonl"
rows = [json.loads(line) for line in open(path) if line.strip()]


def outcome(r):
    if "stopped" in r:
        return "process stopped (timeout or crash)"
    if r["threw"]:
        return "interpreter threw"
    if r["errors"]:
        return "detector errors"
    if r["console"]:
        return "console output"
    if not r["pass"]:
        return "ran, result differs from @expects"
    return "ran, result matches @expects"


counts = collections.Counter(outcome(r) for r in rows)
modules = {r["module"] for r in rows}
print(f"{len(rows)} runs in {len(modules)} modules")
for name, n in counts.most_common():
    print(f"  {n:6}  {name}")

trusted = [r for r in rows if outcome(r) == "ran, result matches @expects"]
print(f"\nRaces in trusted runs: {sum(1 for r in trusted if r['races'])}")
sites = collections.defaultdict(set)
for r in rows:
    if r.get("races"):
        trust = "trusted" if outcome(r) == "ran, result matches @expects" else "untrusted"
        for s in r["sites"]:
            sites[(trust, s)].add(f"{r['module']} {r['function']} @{r['size']}")
for (trust, site), where in sorted(sites.items()):
    print(f"  [{trust}] {site}")
    for w in sorted(where)[:4]:
        print(f"      {w}")
    if len(where) > 4:
        print(f"      ... {len(where) - 4} more")

print("\nMost common failures:")
messages = collections.Counter()
for r in rows:
    o = outcome(r)
    if o == "interpreter threw":
        messages[(o, r["threw"][:120])] += 1
    elif o == "detector errors":
        messages[(o, r["errors"][0][:120])] += 1
    elif o == "console output":
        messages[(o, r["console"][0][:120])] += 1
    elif o.startswith("process"):
        messages[(o, f"{r['module']} test {r['index']}")] += 1
for (o, m), n in messages.most_common(25):
    print(f"  {n:5}  {o}: {m}")

print("\nResult differs from @expects (module: count):")
wrong = collections.Counter(r["module"] for r in rows if outcome(r) == "ran, result differs from @expects")
for m, n in wrong.most_common(20):
    print(f"  {n:5}  {m}")

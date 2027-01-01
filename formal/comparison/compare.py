#!/usr/bin/env python3
"""Compares the Lean engine model with the Rust engine. See README.md.

This file contains no RST formulas. It generates inputs, runs both engines and
compares what they return.
"""

import argparse
import hashlib
import json
import subprocess
import sys
from collections import Counter
from pathlib import Path

HERE = Path(__file__).resolve().parent
FORMAL = HERE.parent
REPO = FORMAL.parent
MAX = 2**64 - 1
OPERATORS = ["scale", "fillTo", "cap", "floor", "subtract", "complement", "reserveC"]
CATALOGUE = json.loads((REPO / "docs/spec/v1-errors.json").read_text())["errors"]
CODES = {e["id"]: e["code"] for e in CATALOGUE}
STAGES = {e["id"]: e["stage"] for e in CATALOGUE}


# --- Random values ---------------------------------------------------------


class SplitMix64:
    def __init__(self, seed):
        self.state = seed & MAX

    def next(self):
        self.state = (self.state + 0x9E3779B97F4A7C15) & MAX
        z = self.state
        z = ((z ^ (z >> 30)) * 0xBF58476D1CE4E5B9) & MAX
        z = ((z ^ (z >> 27)) * 0x94D049BB133111EB) & MAX
        return z ^ (z >> 31)

    def below(self, n):
        """0 to n − 1. The slight bias of a remainder does not matter here."""
        return self.next() % n

    def between(self, low, high):
        return low + self.below(high - low + 1)

    def pick(self, items):
        return items[self.below(len(items))]

    def chance(self, percent):
        return self.below(100) < percent


SPECIAL = sorted(
    {
        v
        for centre in (0, 1, 10000, 2**32, 2**63, MAX, MAX // 10000, MAX // 2, MAX // 3)
        for v in range(centre - 2, centre + 3)
        if 0 <= v <= MAX
    }
)


def clamp(v, high=MAX):
    return max(0, min(v, high))


def wide(r):
    """Any u64, favouring small values, powers of two and boundaries."""
    kind = r.below(5)
    if kind == 0:
        return r.below(100)
    if kind == 1:
        return r.pick(SPECIAL)
    if kind == 2:
        return clamp((1 << r.below(64)) + r.between(-1, 1))
    return r.next() >> (r.below(64) if kind == 3 else 0)


def scale_parameter(r):
    return r.pick([0, 1, 2, 4999, 5000, 5001, 9998, 9999, 10000]) if r.chance(30) else r.below(10001)


# --- Inputs ----------------------------------------------------------------


def good_step(r, b, c, d, near):
    op = r.pick(OPERATORS)
    if op == "complement":
        return op, None
    if op == "scale":
        return op, scale_parameter(r)
    if not near:
        return op, wide(r)
    base = {"fillTo": b, "reserveC": c}.get(op, 0)
    return op, clamp(base + r.between(-2, d + 2))


def bad_step(r):
    kind = r.below(3)
    if kind == 0:
        return r.pick([o for o in OPERATORS if o != "complement"]), None
    if kind == 1:
        return "complement", wide(r)
    return "scale", r.pick([10001, 10002, 20000, MAX, max(10001, wide(r))])


def steps_for(r, b, c, d, near=True, count=None):
    return [good_step(r, b, c, d, near) for _ in range(count or r.between(1, 8))]


def small_state(r):
    top = r.pick([5, 50, 100000])
    a = r.between(1, top)
    return a, r.below(top + 1), r.below(top + 1), r.between(1, a)


def wide_state(r):
    """A valid state across the whole u64 range."""
    a = max(1, wide(r))
    b = clamp(wide(r), MAX - a)
    c = clamp(wide(r), MAX - a - b)
    d = r.pick([a, max(1, a - r.below(min(a, 3))), max(1, min(a, wide(r))), 1 + r.below(a)])
    return a, b, c, d


def encode(op, p):
    return f"{op}:{'-' if p is None else p}"


def rule(a, b, c, d, steps):
    return " ".join(["R", *map(str, (a, b, c, d)), *(encode(*s) for s in steps)])


# --- Groups ----------------------------------------------------------------
# Each returns (case, stage, step). `stage` is the validation stage that must
# fail given the faults inserted (0 for none), or None if no claim is made.
# `step` is the step index that must be reported for stage 2.


def valid_small(r):
    a, b, c, d = small_state(r)
    return rule(a, b, c, d, steps_for(r, b, c, d)), 0, None


def valid_wide(r):
    a, b, c, d = wide_state(r)
    return rule(a, b, c, d, steps_for(r, b, c, d, near=r.chance(50))), 0, None


def scale_rounding(r):
    p = r.between(1, 10000)
    k = r.below(r.pick([10, 10**6, MAX * p // 10000]) + 1)
    # The smallest d with d × p ≥ 10000 × k, and its neighbours.
    d = max(1, clamp((10000 * k + p - 1) // p + r.between(-1, 1)))
    a = clamp(d + r.below(3))
    b = clamp(r.below(1000), MAX - a)
    c = clamp(r.below(1000), MAX - a - b)
    steps = [("scale", p)] + [good_step(r, b, c, d, True) for _ in range(r.below(8))]
    return rule(a, b, c, d, steps), 0, None


def sum_boundary(r):
    total = MAX + r.between(-2, 2)
    a = max(1, min(wide(r), total))
    b = clamp(r.next() % (total - a + 1))
    c = clamp(total - a - b)
    if r.chance(50):
        b, c = c, b
    d = 1 + r.below(a)
    return rule(a, b, c, d, steps_for(r, b, c, d)), 3 if a + b + c > MAX else 0, None


def debit_boundary(r):
    a, b, c, _ = small_state(r) if r.chance(50) else wide_state(r)
    if r.chance(10):
        a = 0
    d = clamp(r.pick([0, 1, a - 1, a, a + 1]))
    stage = 4 if d == 0 else 5 if d > a else 0
    return rule(a, b, c, d, steps_for(r, b, c, d)), stage, None


def step_count(r):
    a, b, c, d = small_state(r)
    n = r.pick([0, 1, 8, 9, r.between(10, 20)])
    steps = steps_for(r, b, c, d, count=n) if n else []
    return rule(a, b, c, d, steps), 0 if 1 <= n <= 8 else 1, None


def insert_bad_steps(r, steps):
    """Replaces one or more steps with invalid ones. Returns the first index."""
    chosen = {r.below(len(steps)) for _ in range(r.between(1, 3))}
    for i in chosen:
        steps[i] = bad_step(r)
    return min(chosen)


def bad_parameter(r):
    a, b, c, d = small_state(r)
    steps = steps_for(r, b, c, d)
    first = insert_bad_steps(r, steps)
    return rule(a, b, c, d, steps), 2, first


FAULT_SETS = Counter()


def several_faults(r):
    """At least two stages fail. A debit cannot be both zero and too large."""
    while True:
        faults = {s for s in (1, 2, 3, 4, 5) if r.chance(50)}
        if {4, 5} <= faults:
            faults.discard(r.pick([4, 5]))
        if len(faults) >= 2:
            break
    FAULT_SETS["stages " + " + ".join(map(str, sorted(faults)))] += 1
    a, b, c, d = small_state(r)
    if 3 in faults:
        b = MAX - r.below(a)  # a + b exceeds or equals the limit
        c = r.between(a, MAX)  # c then certainly pushes the sum over it
    if 4 in faults:
        d = 0
    if 5 in faults:
        d = a + r.pick([1, 2, r.between(1, 1000), MAX - a])
    steps = steps_for(r, b, c, min(d, 1000), count=r.between(9, 12) if 1 in faults else None)
    first = insert_bad_steps(r, steps) if 2 in faults else None
    stage = min(faults)
    return rule(a, b, c, d, steps), stage, first if stage == 2 else None


def corrupted_rule(r):
    a, b, c, d = small_state(r) if r.chance(70) else (wide(r), wide(r), wide(r), wide(r))
    slots = steps_for(r, b, c, clamp(d, 10**6), count=8)
    if r.chance(50):
        insert_bad_steps(r, slots)
    length = r.pick([0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 2**32, MAX])
    return " ".join(["C", *map(str, (a, b, c, d, length)), *(encode(*s) for s in slots)]), None, None


def operator_only(r):
    b, c, d, q = (wide(r) for _ in range(4))
    op = r.pick(OPERATORS + ["scale"] * 3)
    if r.chance(50):
        q = clamp(q, d)
    p = None if op == "complement" else wide(r)
    if op == "scale" and r.chance(50):
        if r.chance(50):
            # Both factors are near 2^64, so the product is near 2^128.
            q, p = MAX - r.below(3), MAX - r.below(3)
        elif q > 10000:
            # The quotient is at, or next to, 2^64.
            p = clamp(2**64 * 10000 // q + r.between(-1, 1))
    return f"A {b} {c} {d} {q} {r.below(9)} {encode(op, p)}", None, None


def transition_only(r):
    if r.chance(50):
        a, b, c, d = wide_state(r)
        q = clamp(r.pick([0, d, d + 1, r.below(d + 1)]))
    else:
        a, b, c, d, q = (wide(r) for _ in range(5))
        q = clamp(q, d) if r.chance(70) else q
        d = clamp(d, a) if r.chance(50) else d
    return f"T {a} {b} {c} {d} {q}", None, None


def conservation_only(r):
    a, b, c, d = wide_state(r) if r.chance(80) else (wide(r) for _ in range(4))
    # Move an amount from A to C, then sometimes disturb one balance slightly.
    moved = min(d, a, MAX - c)
    closing = [a - moved, b, c + moved]
    if r.chance(60):
        i = r.below(3)
        closing[i] = clamp(closing[i] + r.pick([-2, -1, 1, 2]))
    return "K " + " ".join(map(str, (a, b, c, *closing))), None, None


GROUPS = [
    (16, valid_small),
    (18, valid_wide),
    (10, scale_rounding),
    (8, sum_boundary),
    (8, debit_boundary),
    (5, step_count),
    (8, bad_parameter),
    (10, several_faults),
    (7, corrupted_rule),
    (5, operator_only),
    (3, transition_only),
    (2, conservation_only),
]
assert sum(w for w, _ in GROUPS) == 100


def generate(seed, count):
    r = SplitMix64(seed)
    table = [g for weight, g in GROUPS for _ in range(weight)]
    for _ in range(count):
        group = r.pick(table)
        yield (group.__name__.replace("_", "-"), *group(r))


def grid():
    """Every combination of boundary values for each operator, without validation."""
    values = [0, 1, 10000, MAX // 10000, 2**63, MAX - 1, MAX]
    for op in OPERATORS:
        for d in values:
            for q in values:
                for p in [None] if op == "complement" else values:
                    for balance in values if op in ("fillTo", "reserveC") else [0]:
                        # Different values, so that reading the wrong one shows.
                        b, c = (balance, 5) if op == "fillTo" else (5, balance)
                        yield f"A {b} {c} {d} {q} 0 {encode(op, p)}"


# --- Shared vectors --------------------------------------------------------


def vectors():
    """Yields each shared vector with its recorded result."""
    for name in ("curated", "generated"):
        path = REPO / f"tests/vectors/v1/{name}.json"
        for v in json.loads(path.read_text())["vectors"]:
            i, e = v["input"], v["expected"]
            steps = [(s["operator"], s.get("parameter")) for s in i["steps"]]
            case = rule(*(i["state"][k] for k in "abc"), i["debit"], steps)
            if "ok" in e:
                ok = e["ok"]
                want = " ".join(["ok", *(ok["state"][k] for k in "abc"), ok["q"], *ok["trace"]])
            else:
                error = e["error"]
                want = f"err {error['id']} {CODES[error['id']]} {error.get('stepIndex', '-')}"
            yield v["name"], case, want


# --- Running ---------------------------------------------------------------


def run_engines(out, label, cases, runners):
    path = out / f"{label}-cases.txt"
    path.write_text("".join(c + "\n" for c in cases))
    jobs = {n: subprocess.Popen([exe, path, out / f"{label}-{n}.txt"]) for n, exe in runners.items()}
    results = []
    for name, job in jobs.items():
        if job.wait() != 0:
            sys.exit(f"the {name} runner failed on the {label} cases")
        lines = (out / f"{label}-{name}.txt").read_text().splitlines()
        if len(lines) != len(cases):
            sys.exit(f"the {name} runner returned {len(lines)} results for {len(cases)} {label} cases")
        results.append(lines)
    return results, hashlib.sha256(path.read_bytes()).hexdigest()


def table(title, counter, total=None):
    print(f"\n{title}")
    for key, n in sorted(counter.items()):
        share = f"  {100 * n / total:5.1f}%" if total else ""
        print(f"  {key:<34}{n:>9,}{share}")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--seed", type=int, default=1)
    parser.add_argument("--count", type=int, default=200_000)
    parser.add_argument("--out", type=Path, default=HERE / "out")
    parser.add_argument("--rust-runner", type=Path, help="use this Rust runner instead of building one")
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)

    rust = args.rust_runner
    if rust is None:
        crate = HERE / "rust-runner"
        subprocess.run(["cargo", "build", "--release", "--locked", "--quiet"], cwd=crate, check=True)
        rust = crate / "target/release/rst-compare-runner"
    subprocess.run(["lake", "build", "--quiet", "compare-runner"], cwd=FORMAL, check=True)
    runners = {"rust": rust, "lean": FORMAL / ".lake/build/bin/compare-runner"}

    mismatches = []

    # Shared vectors: each engine against the recorded result.
    named = list(vectors())
    (rust_v, lean_v), _ = run_engines(args.out, "vectors", [c for _, c, _ in named], runners)
    for (name, case, want), got_rust, got_lean in zip(named, rust_v, lean_v):
        if not got_rust == got_lean == want:
            mismatches.append((f"vector {name}", case, got_rust, got_lean, want))
    print(f"shared vectors: {len(named)}, mismatches: {len(mismatches)}")

    # Boundary grid: the engines against each other.
    grid_cases = list(grid())
    (rust_b, lean_b), _ = run_engines(args.out, "grid", grid_cases, runners)
    bad = [x for x in zip(grid_cases, rust_b, lean_b) if x[1] != x[2]]
    mismatches += [("grid", *x, "-") for x in bad]
    print(f"boundary grid: {len(grid_cases):,}, mismatches: {len(bad)}")

    # Generated cases: the engines against each other, and against the stage
    # that the inserted faults require.
    generated = list(generate(args.seed, args.count))
    cases = [case for _, case, _, _ in generated]
    (rust_g, lean_g), digest = run_engines(args.out, "generated", cases, runners)
    engine_mismatches = precedence_mismatches = 0
    groups, results, errors, kinds, operators, lengths, features = (Counter() for _ in range(7))
    for (group, case, stage, step), got_rust, got_lean in zip(generated, rust_g, lean_g):
        fields, got = case.split(" "), got_rust.split(" ")
        if got_rust != got_lean:
            engine_mismatches += 1
            mismatches.append((group, case, got_rust, got_lean, "-"))
        if stage is not None:
            # Judge both engines, so that a shared error is not missed.
            features["precedence or validity checked"] += 1
            for answer in {got_rust, got_lean}:
                parts = answer.split(" ")
                actual = STAGES.get(parts[1]) if parts[0] == "err" else 0 if parts[0] == "ok" else None
                if actual != stage or (step is not None and parts[3] != str(step)):
                    precedence_mismatches += 1
                    want = f"stage {stage}" + ("" if step is None else f", step {step}")
                    mismatches.append((group, case, got_rust, got_lean, want))
                    break
        groups[group] += 1
        kinds[fields[0]] += 1
        results["success" if got[0] == "ok" else "error"] += 1
        if got[0] == "err":
            errors[got[1]] += 1
        if fields[0] == "R" and got[0] == "ok":
            steps, trace = fields[5:], list(map(int, got[5:]))
            lengths[f"{len(steps)} steps"] += 1
            for text, q in zip(steps, trace):
                op, _, p = text.partition(":")
                operators[op] += 1
                if op == "scale":
                    features["scale steps that round"] += int(q) * int(p) % 10000 != 0
                    features["scale steps that are exact"] += int(q) * int(p) % 10000 == 0
                    features["scale products above u64"] += int(q) * int(p) > MAX
        if fields[0] == "A" and fields[6].startswith("scale"):
            product = int(fields[4]) * int(fields[6][6:])
            features["A: scale products within 2^67 of 2^128"] += product > 2**128 - 2**67
            features["A: scale quotients within 1 of 2^64"] += abs(product // 10000 - 2**64) <= 1

    print(f"generated cases: {args.count:,}, seed {args.seed}")
    print(f"input SHA-256: {digest}")
    print(f"engine mismatches: {engine_mismatches}")
    print(f"precedence mismatches: {precedence_mismatches}")
    table("Groups", groups, args.count)
    table("Case kinds", kinds, args.count)
    table("Results", results, args.count)
    table("Errors returned", errors)
    table("Steps executed in successful R cases", operators)
    table("Rule lengths in successful R cases", lengths)
    table("Simultaneous faults", FAULT_SETS)
    table("Other coverage", features)

    (args.out / "mismatches.txt").write_text(
        "".join(
            f"group:    {g}\ninput:    {c}\nrust:     {a}\nlean:     {b}\nrequired: {w}\n\n"
            for g, c, a, b, w in mismatches
        )
    )
    missing = [n for n in CODES if not errors[n]]
    missing += [o for o in OPERATORS if not operators[o]]
    missing += [g.__name__ for _, g in GROUPS if not groups[g.__name__.replace("_", "-")]]
    print(f"\nnot covered: {', '.join(missing) or 'nothing'}")
    print(f"TOTAL MISMATCHES: {len(mismatches)}")
    for m in mismatches[:10]:
        print("  ", " | ".join(m))
    sys.exit(1 if mismatches or missing else 0)


if __name__ == "__main__":
    main()

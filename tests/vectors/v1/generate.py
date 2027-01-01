#!/usr/bin/env python3
"""Generates the RST V1 reference vectors.

The expected results come from the small model below, written from
docs/spec/v1.md and docs/spec/v1-errors.md. It does not call the Rust engine.
Python integers cannot overflow, so bounds are checked explicitly.

  generate.py           write the vector files
  generate.py --check   fail if the files differ from what would be written
"""

import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
U64_MAX = 2**64 - 1
OPERATORS = ["scale", "fillTo", "cap", "floor", "subtract", "complement", "reserveC"]


# --- Model -----------------------------------------------------------------


class RstError(Exception):
    def __init__(self, name, step=None):
        super().__init__(name)
        self.id = "RST_V1_" + name
        self.step = step


def monus(x, y):
    """Saturating subtraction, written ⊖ in the specification."""
    return x - y if x >= y else 0


def apply(operator, p, q, b, c, d):
    if operator == "scale":
        return q * p // 10000
    if operator == "fillTo":
        return min(q, monus(p, b))
    if operator == "cap":
        return min(q, p)
    if operator == "floor":
        return max(q, min(p, d))
    if operator == "subtract":
        return monus(q, p)
    if operator == "complement":
        return d - q
    if operator == "reserveC":
        return min(q, monus(d, monus(p, c)))
    raise ValueError(operator)


def execute(state, d, steps):
    a, b, c = state
    if not 1 <= len(steps) <= 8:
        raise RstError("STEP_COUNT_OUT_OF_RANGE")
    for index, (operator, p) in enumerate(steps):
        if operator == "complement":
            if p is not None:
                raise RstError("PARAMETER_NOT_PERMITTED", index)
        elif p is None:
            raise RstError("PARAMETER_MISSING", index)
        elif p > (10000 if operator == "scale" else U64_MAX):
            raise RstError("PARAMETER_OUT_OF_RANGE", index)
    if a + b + c > U64_MAX:
        raise RstError("BALANCE_SUM_OVERFLOW")
    if d == 0:
        raise RstError("DEBIT_ZERO")
    if d > a:
        raise RstError("DEBIT_EXCEEDS_BALANCE")

    trace = [d]
    for operator, p in steps:
        trace.append(apply(operator, p, trace[-1], b, c, d))
        assert 0 <= trace[-1] <= d
    q = trace[-1]
    closing = (a - d, b + q, c + d - q)
    assert sum(closing) == a + b + c and min(closing) >= 0
    return trace, closing


# --- Encoding --------------------------------------------------------------


def balances(state):
    return dict(zip("abc", map(str, state)))


def vector(name, state, d, steps):
    encoded = []
    for operator, p in steps:
        step = {"operator": operator}
        if p is not None:
            step["parameter"] = str(p)
        encoded.append(step)
    try:
        trace, closing = execute(state, d, steps)
        expected = {
            "ok": {"trace": [str(q) for q in trace], "q": str(trace[-1]), "state": balances(closing)}
        }
    except RstError as error:
        expected = {"error": {"id": error.id}}
        if error.step is not None:
            expected["error"]["stepIndex"] = error.step
    return {
        "name": name,
        "input": {"state": balances(state), "debit": str(d), "steps": encoded},
        "expected": expected,
    }


def render(vectors):
    assert len({v["name"] for v in vectors}) == len(vectors), "duplicate name"
    lines = ",\n".join("    " + json.dumps(v) for v in vectors)
    return '{\n  "format": "rst-v1-test-vectors",\n  "version": 1,\n  "vectors": [\n' + lines + "\n  ]\n}\n"


# --- Curated cases ---------------------------------------------------------

S = (60, 30, 10)
M = U64_MAX
COMPLEMENT = ("complement", None)


def curated():
    cases = [
        # Recovered examples from docs/spec/v1.md, section 4.
        ("spec/worked-example", S, 15, [("scale", 8000), ("cap", 10)]),
        ("spec/ordering-example", S, 15, [("cap", 10), ("scale", 8000)]),
        # Derived examples from docs/spec/v1.md.
        ("spec/reserveC", S, 15, [("reserveC", 20)]),
        ("spec/reserveC-undone-by-floor", S, 15, [("reserveC", 20), ("floor", 12)]),
        ("spec/fillTo", S, 15, [("fillTo", 35)]),
        ("spec/fillTo-undone-by-floor", S, 15, [("fillTo", 35), ("floor", 12)]),
        ("spec/fillTo-undone-by-complement", S, 15, [("fillTo", 35), COMPLEMENT]),
        ("spec/rounding-to-c", S, 15, [("scale", 5000)]),
        ("spec/rounding-to-b", S, 15, [("scale", 5000), COMPLEMENT]),
        ("spec/repeated-scale", (7, 0, 0), 7, [("scale", 7000), ("scale", 7000)]),
        ("spec/single-scale", (7, 0, 0), 7, [("scale", 4900)]),
        # Parameter boundaries.
        ("scale/zero", S, 15, [("scale", 0)]),
        ("scale/one", S, 15, [("scale", 1)]),
        ("scale/below-maximum", S, 15, [("scale", 9999)]),
        ("scale/maximum", S, 15, [("scale", 10000)]),
        ("scale/smallest-debit", S, 1, [("scale", 9999)]),
        ("fillTo/zero", S, 15, [("fillTo", 0)]),
        ("fillTo/equal-to-b", S, 15, [("fillTo", 30)]),
        ("fillTo/one-above-b", S, 15, [("fillTo", 31)]),
        ("fillTo/unreachable", S, 15, [("fillTo", 100)]),
        ("fillTo/maximum", S, 15, [("fillTo", M)]),
        ("cap/zero", S, 15, [("cap", 0)]),
        ("cap/equal-to-debit", S, 15, [("cap", 15)]),
        ("cap/maximum", S, 15, [("cap", M)]),
        ("floor/zero", S, 15, [("cap", 4), ("floor", 0)]),
        ("floor/raises", S, 15, [("cap", 4), ("floor", 9)]),
        ("floor/limited-to-debit", S, 15, [("cap", 4), ("floor", 16)]),
        ("floor/maximum", S, 15, [("cap", 4), ("floor", M)]),
        ("subtract/zero", S, 15, [("subtract", 0)]),
        ("subtract/exact", S, 15, [("subtract", 15)]),
        ("subtract/saturates", S, 15, [("subtract", 16)]),
        ("subtract/maximum", S, 15, [("subtract", M)]),
        ("complement/once", S, 15, [COMPLEMENT]),
        ("complement/twice", S, 15, [("cap", 4), COMPLEMENT, COMPLEMENT]),
        ("complement/eight-times", S, 15, [COMPLEMENT] * 8),
        ("complement/around-subtract", S, 15, [("cap", 4), COMPLEMENT, ("subtract", 3), COMPLEMENT]),
        ("complement/around-fillTo", S, 15, [("cap", 4), COMPLEMENT, ("fillTo", 33), COMPLEMENT]),
        ("reserveC/zero", S, 15, [("reserveC", 0)]),
        ("reserveC/equal-to-c", S, 15, [("reserveC", 10)]),
        ("reserveC/one-above-c", S, 15, [("reserveC", 11)]),
        ("reserveC/unreachable", S, 15, [("reserveC", 100)]),
        ("reserveC/maximum", S, 15, [("reserveC", M)]),
        # Opening balances, not intermediate ones, are read at every step.
        ("pipeline/fillTo-twice", S, 15, [("fillTo", 40), ("fillTo", 40)]),
        ("pipeline/all-seven", (1000, 200, 50), 400,
         [("scale", 7500), ("fillTo", 480), ("cap", 250), ("floor", 100), ("subtract", 30), COMPLEMENT, ("reserveC", 300)]),
        ("pipeline/eight-steps", (1000, 200, 50), 999, [("scale", 9999)] * 8),
        # State boundaries.
        ("state/debit-everything", S, 60, [("scale", 5000)]),
        ("state/empty-recipients", (15, 0, 0), 15, [("fillTo", 5)]),
        ("state/maximum-debit", (M, 0, 0), M, [("scale", 9999)]),
        ("state/maximum-debit-identity", (M, 0, 0), M, [("scale", 10000)]),
        ("state/maximum-total", (M - 2, 1, 1), M - 2, [("scale", 3333), COMPLEMENT]),
        ("state/maximum-b", (1, M - 1, 0), 1, [("cap", 1)]),
        ("state/maximum-c", (1, 0, M - 1), 1, [("cap", 0)]),
        # Errors.
        ("error/no-steps", S, 15, []),
        ("error/nine-steps", S, 15, [("cap", 1)] * 9),
        ("error/parameter-missing", S, 15, [("cap", None)]),
        ("error/complement-with-parameter", S, 15, [("complement", 0)]),
        ("error/scale-above-maximum", S, 15, [("scale", 10001)]),
        ("error/scale-u64-maximum", S, 15, [("scale", M)]),
        ("error/intermediate-repair-not-allowed", S, 15, [("scale", 20000), ("cap", 10)]),
        ("error/sum-overflow", (M, 1, 0), 15, [("cap", 1)]),
        ("error/sum-overflow-in-c", (M - 1, 1, 1), 15, [("cap", 1)]),
        ("error/debit-zero", S, 0, [("cap", 1)]),
        ("error/debit-zero-empty-payer", (0, 30, 10), 0, [("cap", 1)]),
        ("error/debit-above-balance", S, 61, [("cap", 1)]),
        ("error/debit-from-empty-payer", (0, 30, 10), 1, [("cap", 1)]),
        # Precedence.
        ("precedence/step-count-before-parameter", (M, M, M), 0, [("scale", 10001)] * 9),
        ("precedence/parameter-before-sum", (M, M, M), 0, [("scale", 10001)]),
        ("precedence/sum-before-zero-debit", (M, 1, 0), 0, [("cap", 1)]),
        ("precedence/sum-before-excess-debit", (1, M, 0), 2, [("cap", 1)]),
        ("precedence/first-invalid-step-range", S, 15, [("cap", 1), ("scale", 10001), ("complement", 1), ("cap", None)]),
        ("precedence/first-invalid-step-not-permitted", S, 15, [("complement", 1), ("cap", None), ("scale", 10001)]),
        ("precedence/first-invalid-step-missing", S, 15, [("cap", 1), COMPLEMENT, ("floor", None), ("scale", 10001)]),
    ]
    for operator in OPERATORS:
        if operator != "complement":
            cases.append((f"error/{operator}-missing-at-last-step", S, 15, [("cap", 1)] * 7 + [(operator, None)]))
    return [vector(*case) for case in cases]


# --- Generated cases -------------------------------------------------------


class Lcg:
    """A fixed generator, so output does not depend on the Python version."""

    def __init__(self, seed):
        self.state = seed

    def below(self, n):
        value = 0
        for _ in range(3):
            self.state = (self.state * 6364136223846793005 + 1442695040888963407) % 2**64
            value = value << 32 | self.state >> 32
        return value % n


def generated(count):
    rng = Lcg(1)
    vectors = []
    for number in range(count):
        # Alternate between small values, where limits interact, and large ones.
        size = [20, 10**6, 10**15, U64_MAX // 3][number % 4]
        a, b, c = (rng.below(size) for _ in range(3))
        a += 1
        d = 1 + rng.below(a)
        steps = []
        for _ in range(1 + rng.below(8)):
            operator = OPERATORS[rng.below(7)]
            if operator == "complement":
                steps.append(COMPLEMENT)
            else:
                # Parameters are placed near the point where each limit takes
                # effect, so that most steps change the value without zeroing it.
                steps.append((operator, {
                    "scale": lambda: 5000 + rng.below(5001),
                    "fillTo": lambda: b + d // 4 + rng.below(d + 1),
                    "cap": lambda: d // 4 + rng.below(d + 1),
                    "floor": lambda: rng.below(d + 1),
                    "subtract": lambda: rng.below(d // 3 + 1),
                    "reserveC": lambda: c + rng.below(d + 1),
                }[operator]()))
        vectors.append(vector(f"generated/{number:03}", (a, b, c), d, steps))
    return vectors


def main():
    check = sys.argv[1:] == ["--check"]
    if sys.argv[1:] and not check:
        sys.exit(__doc__)
    for name, vectors in [("curated.json", curated()), ("generated.json", generated(256))]:
        path, text = HERE / name, render(vectors)
        if not check:
            path.write_text(text, encoding="utf-8")
        elif path.read_text(encoding="utf-8") != text:
            sys.exit(f"{name} is out of date")
        print(f"{name}: {len(vectors)} vectors")


if __name__ == "__main__":
    main()

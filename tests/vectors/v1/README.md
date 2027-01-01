# RST V1 test vectors

Shared expected results for every V1 implementation.

| File | Contents |
|---|---|
| `curated.json` | Specification examples, boundaries, errors and error precedence |
| `generated.json` | 256 pseudo-random valid rules, from a fixed seed |
| `generate.py` | Writes both files from its own small model of the specification, without using the Rust engine |

```
python3 tests/vectors/v1/generate.py          # write the files
python3 tests/vectors/v1/generate.py --check  # confirm they are up to date
```

The Rust engine and the Python model were written from the same specification. Their agreement is evidence that the engine follows it, not a formal proof.

## Format

This format is for tests only. The public RST JSON format is still open (Q-N-1).

- Balances, debits, parameters and pipeline values are decimal strings, because JavaScript numbers cannot hold every `u64`.
- `parameter` is absent when none is supplied.
- `expected.ok.trace` starts with `q₀ = d` and then lists the value after each step.
- `expected.error` has the `id` from `docs/spec/v1-errors.json`, and a zero-based `stepIndex` when one applies.

Once V1 is approved, existing vectors should not change. Add new ones instead.

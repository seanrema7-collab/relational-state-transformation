# Shared rules

Rules for both versions. Labels are defined in [../README.md](../README.md).

## Confirmed

- Execution is deterministic.
- Arithmetic is exact integer arithmetic.
- Value is conserved.
- The Rust engine is the shared mathematical execution layer.
- Transformation logic is separate from Solana settlement.
- Authorization is explicit.
- **Checked arithmetic:** all arithmetic explicitly detects overflow and underflow and returns a deterministic error.
- **Failure atomicity:** a failed transformation does not produce or expose partially applied state. The engine returns an error without mutating the original state.

The V1 state transition and its arithmetic validation requirements are in [v1.md, section 2](v1.md#2-state-transition).

Floor rounding is CONFIRMED for V1. For V2 it is OPEN (Q-V2-7).

## Derived

- **Saturating operations are not underflows.** An operation defined as saturating, such as `⊖` in V1, has a defined result, so it does not conflict with checked arithmetic.
- **The order of checks is part of the specification.** If an input fails more than one check, the error is deterministic only if the order is fixed. The order is CONFIRMED for V1 (DD-8 in [v1.md](v1.md#approved-design-decisions)) and OPEN for V2 (Q-N-4).
- **No floating point** in the calculation of any amount.
- **Same inputs, same outputs.** The engine cannot read a clock, random source, network or account itself. Anything that affects a result must be an explicit input.
- **Rounding cannot destroy value.** When division rounds down, the leftover base units must still belong to a defined balance, or conservation fails. For V2, where they go is PARTIAL: reaching the final recipient through the remainder depends on V2-8, which is not confirmed (see [v2.md](v2.md#recorded-but-not-confirmed)). In V1 they stay within the debit `d`, which is shared exactly between B and C: see [v1.md, section 4](v1.md#4-pipeline).

### Example: why the rounding destination matters

This illustrates floor division only. It is not an operator definition.

```
Divide 100 base units by 3, rounding down: 33
33 + 33 + 33 = 99
1 base unit remains and must be assigned
```

## Proposed

- Store amounts as `u64` and use `u128` for intermediate products. A `u64 × u64` product always fits in `u128`.
- Return an error on division by zero.
- Never silently clamp a result, unless an operator's definition says so.
- Write amounts in JSON as decimal strings, because JavaScript numbers cannot represent every integer above 2^53.
- Define one canonical binary encoding for rules, and compute any hash or signature over that encoding, not over JSON.

If existing V1 behaviour differs from any proposal here, **V1 behaviour wins** and the proposal must change.

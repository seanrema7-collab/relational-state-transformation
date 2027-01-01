# Shared rules

Rules for both versions. Labels are defined in [../README.md](../README.md).

## Confirmed

- Execution is deterministic.
- Arithmetic is exact integer arithmetic.
- Value is conserved.
- The Rust engine is the shared mathematical execution layer.
- Transformation logic is separate from Solana settlement.
- Authorization is explicit.

The V1 state transition and its arithmetic validation requirements are in [v1.md, section 2](v1.md#2-state-transition).

Floor rounding is CONFIRMED for V1. For V2 it is OPEN (Q-V2-7).

## Derived

- **No floating point** in the calculation of any amount.
- **Same inputs, same outputs.** The engine cannot read a clock, random source, network or account itself. Anything that affects a result must be an explicit input.
- **Rounding cannot destroy value.** When division rounds down, the leftover base units must still belong to a defined balance, or conservation fails. In V2 they reach the final recipient through the remainder. In V1 their destination is OPEN (Q-V1-4).

### Example: why the rounding destination matters

This illustrates floor division only. It is not an operator definition.

```
Divide 100 base units by 3, rounding down: 33
33 + 33 + 33 = 99
1 base unit remains and must be assigned
```

## Proposed

- Store amounts as `u64` and use `u128` for intermediate products. A `u64 × u64` product always fits in `u128`.
- Return an error on overflow, underflow and division by zero. Never wrap or silently clamp, unless an operator's definition says so.
- Make execution all-or-nothing: an error produces no partial result.
- Write amounts in JSON as decimal strings, because JavaScript numbers cannot represent every integer above 2^53.
- Define one canonical binary encoding for rules, and compute any hash or signature over that encoding, not over JSON.

If existing V1 behaviour differs from any proposal here, **V1 behaviour wins** and the proposal must change.

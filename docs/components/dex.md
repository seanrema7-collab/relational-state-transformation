# RST DEX and AMM infrastructure

**Status:** DEPLOYED on Mainnet (EV-47, EV-48, EV-50, EV-55). No pricing formula or source code is in this repository, so how it works is still REPORTED (EV-35). See the [register](../evidence-register.md#rst-dex).

## Purpose

A **decentralized exchange** (DEX) lets people exchange one token for another without giving custody to a company. Many use an **automated market maker** (AMM): a program that holds reserves of both tokens and sets the price with a formula, so that no matching buyer or seller is needed.

Such a program depends on exact arithmetic. Small rounding errors, repeated over many trades, can be used to drain reserves. That is the kind of problem RST's engine is designed to avoid.

## One asset is not enough for a swap

**V1 and V2 both handle a single asset, but a swap involves two.**

For one asset, conservation is a single equation. For a swap of X for Y, it has to hold for each asset separately:

```
Σ Δxᵢ = 0        Σ Δyᵢ = 0
```

The two cannot be added together, because one X is not worth one Y. Conservation also does not say what the **price** should be. That needs a separate pricing rule.

The current RST engine therefore cannot express a swap by itself. How the RST DEX handles this is OPEN, including for the WSOL/USDC pool, which holds two assets. It is not assumed here that V2 solves it.

## What is open

| Question | Why it matters |
|---|---|
| The pricing formula | It determines every trade |
| Where the RST engine is used: pricing, fees, or neither | It decides which V1 results apply, if any |
| Rounding direction | It must not favour the trader over the reserves |
| Fees and who receives them | They are part of conservation |
| Protection against price movement and front-running | Traders need limits on the price they accept |
| Who owns deposited reserves, and how shares are calculated | It determines what depositors can withdraw |

No pricing formula is suggested here, and none of the V1 proofs is about a DEX or an AMM.

## Evidence needed

The pricing specification, source code, a verifiable build and an independent audit.

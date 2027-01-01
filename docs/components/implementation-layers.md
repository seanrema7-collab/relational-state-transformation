# Rust and TypeScript layers

**Status:** the V1 Rust engine is IMPLEMENTED (EV-10). The TypeScript layer is PROPOSED (EV-31).

## Purpose

RST needs the same calculation in very different places: in a browser preview, in tests and on-chain. Writing it separately for each would risk small differences, and a difference means that a user could approve one amount and settle another.

The design avoids this by having **one engine**, in Rust, which everything else calls.

## Rust

| | |
|---|---|
| Location | [`crates/rst-core`](../../crates/rst-core) |
| Covers | V1 only |
| Standard library | Not used (`no_std`), so that it can run in restricted environments |
| Runtime dependencies | None |
| `unsafe` code | Forbidden |

Rust suits this because it can compile both for Solana programs and for WebAssembly, which runs in browsers. Neither build of RST has been published, and the engine has not been measured inside a Solana program.

This crate was written from the recovered V1 specification. It is not the original RST source code.

## TypeScript

PROPOSED. No TypeScript code exists in this repository.

TypeScript is the usual language for web applications on Solana. The proposed SDK would:

- build rules and check their format
- call the Rust engine, compiled to WebAssembly, for previews
- prepare transactions for a wallet to sign

It would **not** repeat the operator arithmetic. JavaScript's ordinary numbers are exact only up to 2⁵³, while token amounts can reach 2⁶⁴ − 1. The SDK would therefore use `bigint`, and decimal strings in JSON.

The rule encoding and the JSON format are OPEN.

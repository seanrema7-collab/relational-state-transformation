//! Mathematical engine for Relational State Transformation (RST).
//!
//! The engine is a pure function of its inputs. It knows nothing about
//! accounts, signatures or token transfers; those belong to settlement.
//!
//! Only V1 is implemented. Its specification is `docs/spec/v1.md`, and
//! identifiers such as `AV-3` and `DD-5` in comments refer to that document.

#![no_std]
#![forbid(unsafe_code)]
#![warn(missing_docs)]
#![deny(clippy::arithmetic_side_effects, clippy::float_arithmetic)]

pub mod v1;

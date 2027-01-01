//! RST V1: three balances, seven operators, pipelines of 1–8 steps.
//!
//! ```
//! use rst_core::v1::{Operator, Rule, State, Step};
//!
//! let rule = Rule::new(&[
//!     Step::new(Operator::Scale, 8000),
//!     Step::new(Operator::Cap, 10),
//! ])?;
//! let outcome = rule.execute(&State { a: 60, b: 30, c: 10 }, 15)?;
//!
//! assert_eq!(outcome.trace(), [15, 12, 10]);
//! assert_eq!(outcome.state(), State { a: 45, b: 40, c: 15 });
//! # Ok::<(), rst_core::v1::Error>(())
//! ```

mod engine;
mod error;
mod operator;
mod rule;
mod state;

pub use engine::Outcome;
pub use error::Error;
pub use operator::{Operator, SCALE_DENOMINATOR};
pub use rule::{Rule, Step, MAX_STEPS};
pub use state::State;

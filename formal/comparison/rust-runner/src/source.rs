//! The unmodified `rst-core` V1 source files, compiled here so that private
//! parts can be reached. `rule.rs` and `state.rs` are included as text so that a
//! constructor for corrupted rules, and access to a private check, can be added
//! next to them.
#![allow(dead_code)]

#[path = "../../../../crates/rst-core/src/v1/engine.rs"]
mod engine;
#[path = "../../../../crates/rst-core/src/v1/error.rs"]
mod error;
#[path = "../../../../crates/rst-core/src/v1/operator.rs"]
mod operator;

mod state {
    include!(concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/../../../crates/rst-core/src/v1/state.rs"
    ));

    /// The private method `State::check_conserved`.
    pub fn check_conserved(opening: State, closing: State) -> Result<(), Error> {
        opening.check_conserved(&closing)
    }
}

mod rule {
    include!(concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/../../../crates/rst-core/src/v1/rule.rs"
    ));

    impl Rule {
        /// A rule that `Rule::new` might refuse to create.
        pub fn corrupted(steps: [Step; MAX_STEPS], len: usize) -> Self {
            Self { steps, len }
        }
    }
}

pub use error::Error;
pub use operator::Operator;
pub use rule::{Rule, Step, MAX_STEPS};
pub use state::{check_conserved, State};

use operator::{Checked, Context};

/// `Checked::apply` without checking the parameter first.
pub fn apply(
    op: Operator,
    p: u64,
    (b, c, d): (u64, u64, u64),
    q: u64,
    index: usize,
) -> Result<u64, Error> {
    let checked = match op {
        Operator::Scale => Checked::Scale(p),
        Operator::FillTo => Checked::FillTo(p),
        Operator::Cap => Checked::Cap(p),
        Operator::Floor => Checked::Floor(p),
        Operator::Subtract => Checked::Subtract(p),
        Operator::Complement => Checked::Complement,
        Operator::ReserveC => Checked::ReserveC(p),
    };
    checked.apply(q, Context { d, b, c }, index)
}

/// `State::transition` without validating the input first.
pub fn transition(state: State, d: u64, q: u64) -> Result<State, Error> {
    state.transition(d, q)
}

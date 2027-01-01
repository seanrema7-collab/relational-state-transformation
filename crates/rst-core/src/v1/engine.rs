use super::operator::Context;
use super::{Error, Rule, State, MAX_STEPS};

/// The result of a successful transformation.
#[derive(Debug, Clone, PartialEq, Eq, Hash)]
pub struct Outcome {
    state: State,
    q: u64,
    trace: [u64; MAX_STEPS + 1],
    trace_len: usize,
}

impl Outcome {
    /// The closing balances.
    pub const fn state(&self) -> State {
        self.state
    }

    /// The final pipeline value, which is the amount B receives.
    pub const fn q(&self) -> u64 {
        self.q
    }

    /// Every pipeline value: `q₀ = d`, then the value after each step.
    pub fn trace(&self) -> &[u64] {
        self.trace.get(..self.trace_len).unwrap_or(&[])
    }
}

impl Rule {
    /// Applies the rule to `opening` with debit `d`.
    ///
    /// `opening` is never modified. An error returns no partial result (AV-8).
    pub fn execute(&self, opening: &State, d: u64) -> Result<Outcome, Error> {
        let pipeline = self.revalidate()?;
        opening.validate_debit(d)?;

        let context = Context {
            d,
            b: opening.b,
            c: opening.c,
        };
        let mut trace = [0; MAX_STEPS + 1];
        let mut trace_len: usize = 0;
        let mut q = d;
        let mut slots = trace.iter_mut();
        let mut record = |value: u64| {
            if let Some(slot) = slots.next() {
                *slot = value;
                trace_len = trace_len.saturating_add(1);
            }
        };

        record(q);
        for (index, operator) in pipeline.iter().enumerate() {
            q = operator.apply(q, context, index)?;
            record(q);
        }

        let state = opening.transition(d, q)?;
        Ok(Outcome {
            state,
            q,
            trace,
            trace_len,
        })
    }
}

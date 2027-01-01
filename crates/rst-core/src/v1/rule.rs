use super::operator::Checked;
use super::{Error, Operator};

/// The largest number of steps in a rule.
pub const MAX_STEPS: usize = 8;

/// One step as declared, before validation.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub struct Step {
    /// The operator to apply.
    pub operator: Operator,
    /// Its parameter. Must be `None` for `complement` and `Some` otherwise.
    pub parameter: Option<u64>,
}

impl Step {
    /// A step with a parameter.
    pub const fn new(operator: Operator, parameter: u64) -> Self {
        Self {
            operator,
            parameter: Some(parameter),
        }
    }

    /// The `complement` step.
    pub const fn complement() -> Self {
        Self {
            operator: Operator::Complement,
            parameter: None,
        }
    }
}

/// Fills unused slots. Never executed.
const UNUSED: Step = Step::complement();

/// A validated, ordered pipeline of 1–8 steps.
///
/// Steps are kept exactly as declared (DD-2).
#[derive(Debug, Clone, PartialEq, Eq, Hash)]
pub struct Rule {
    steps: [Step; MAX_STEPS],
    len: usize,
}

impl Rule {
    /// Validates the step count, then every parameter, and stores the steps.
    ///
    /// If several parameters are invalid, the first invalid step is reported.
    pub fn new(steps: &[Step]) -> Result<Self, Error> {
        validate(steps)?;
        let mut stored = [UNUSED; MAX_STEPS];
        for (slot, step) in stored.iter_mut().zip(steps) {
            *slot = *step;
        }
        Ok(Self {
            steps: stored,
            len: steps.len(),
        })
    }

    /// The declared steps, in execution order.
    pub fn steps(&self) -> &[Step] {
        self.steps.get(..self.len).unwrap_or(&[])
    }

    /// Validates the stored steps again (DD-7).
    pub(super) fn revalidate(&self) -> Result<Pipeline, Error> {
        validate(self.steps())
    }
}

/// Steps that have all passed validation.
pub(super) struct Pipeline {
    operators: [Checked; MAX_STEPS],
    len: usize,
}

impl Pipeline {
    pub fn iter(&self) -> impl Iterator<Item = Checked> + '_ {
        self.operators.iter().copied().take(self.len)
    }
}

/// Validation stages 1 and 2 (AV-9, AV-11).
fn validate(steps: &[Step]) -> Result<Pipeline, Error> {
    if steps.is_empty() || steps.len() > MAX_STEPS {
        return Err(Error::StepCountOutOfRange);
    }
    let mut operators = [Checked::Complement; MAX_STEPS];
    for (index, (slot, step)) in operators.iter_mut().zip(steps).enumerate() {
        *slot = Checked::from_step(*step, index)?;
    }
    Ok(Pipeline {
        operators,
        len: steps.len(),
    })
}

#[cfg(test)]
mod tests {
    use super::super::State;
    use super::*;

    const S: State = State {
        a: 60,
        b: 30,
        c: 10,
    };

    /// A corrupted rule, which `Rule::new` would never produce.
    fn corrupted(step: Step, len: usize) -> Rule {
        Rule {
            steps: [step; MAX_STEPS],
            len,
        }
    }

    #[test]
    fn execution_revalidates_the_step_count() {
        let ok = Step::new(Operator::Cap, 1);
        for len in [0, MAX_STEPS + 1, usize::MAX] {
            assert_eq!(
                corrupted(ok, len).execute(&S, 15),
                Err(Error::StepCountOutOfRange)
            );
        }
    }

    #[test]
    fn execution_revalidates_parameters() {
        let bad = Step::new(Operator::Scale, 10_001);
        assert_eq!(
            corrupted(bad, 1).execute(&S, 15),
            Err(Error::ParameterOutOfRange { step: 0 })
        );
    }

    #[test]
    fn execution_revalidates_the_rule_before_the_balances() {
        let bad = Step::new(Operator::Scale, 10_001);
        let overflowing = State {
            a: u64::MAX,
            b: 1,
            c: 0,
        };
        for (state, d) in [(overflowing, 15), (S, 0), (S, 61)] {
            assert_eq!(
                corrupted(bad, 1).execute(&state, d),
                Err(Error::ParameterOutOfRange { step: 0 })
            );
        }
    }
}

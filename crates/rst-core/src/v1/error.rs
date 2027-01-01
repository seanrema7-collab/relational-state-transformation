use core::fmt;

/// A V1 error, as defined in `docs/spec/v1-errors.json`.
///
/// Step indexes are zero-based. Errors carry no user-facing text: use
/// [`Error::id`] to identify one and choose wording in the application.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum Error {
    /// The rule does not have between 1 and 8 steps.
    StepCountOutOfRange,
    /// An operator that requires a parameter has none.
    ParameterMissing {
        /// The first invalid step.
        step: usize,
    },
    /// A parameter was supplied to `complement`.
    ParameterNotPermitted {
        /// The first invalid step.
        step: usize,
    },
    /// A parameter is outside its operator's bounds.
    ParameterOutOfRange {
        /// The first invalid step.
        step: usize,
    },
    /// `a + b + c` exceeds `u64::MAX`.
    BalanceSumOverflow,
    /// The debit is zero.
    DebitZero,
    /// The debit exceeds `a`.
    DebitExceedsBalance,
    /// Implementation fault: a calculated value exceeds `u64::MAX`.
    ArithmeticOverflow {
        /// The step, or `None` while calculating the closing balances.
        step: Option<usize>,
    },
    /// Implementation fault: an ordinary subtraction would be negative.
    ArithmeticUnderflow {
        /// The step, or `None` while calculating the closing balances.
        step: Option<usize>,
    },
    /// Implementation fault: a pipeline value is outside `0..=d`.
    AllocationOutOfRange {
        /// The step, or `None` while calculating the closing balances.
        step: Option<usize>,
    },
    /// Implementation fault: opening and closing sums differ.
    ConservationViolated,
}

impl Error {
    /// The stable identifier shared by every implementation.
    pub const fn id(&self) -> &'static str {
        match self {
            Self::StepCountOutOfRange => "RST_V1_STEP_COUNT_OUT_OF_RANGE",
            Self::ParameterMissing { .. } => "RST_V1_PARAMETER_MISSING",
            Self::ParameterNotPermitted { .. } => "RST_V1_PARAMETER_NOT_PERMITTED",
            Self::ParameterOutOfRange { .. } => "RST_V1_PARAMETER_OUT_OF_RANGE",
            Self::BalanceSumOverflow => "RST_V1_BALANCE_SUM_OVERFLOW",
            Self::DebitZero => "RST_V1_DEBIT_ZERO",
            Self::DebitExceedsBalance => "RST_V1_DEBIT_EXCEEDS_BALANCE",
            Self::ArithmeticOverflow { .. } => "RST_V1_ARITHMETIC_OVERFLOW",
            Self::ArithmeticUnderflow { .. } => "RST_V1_ARITHMETIC_UNDERFLOW",
            Self::AllocationOutOfRange { .. } => "RST_V1_ALLOCATION_OUT_OF_RANGE",
            Self::ConservationViolated => "RST_V1_CONSERVATION_VIOLATED",
        }
    }

    /// The stable numeric code shared by every implementation.
    pub const fn code(&self) -> u32 {
        match self {
            Self::StepCountOutOfRange => 1001,
            Self::ParameterMissing { .. } => 2001,
            Self::ParameterNotPermitted { .. } => 2002,
            Self::ParameterOutOfRange { .. } => 2003,
            Self::BalanceSumOverflow => 3001,
            Self::DebitZero => 4001,
            Self::DebitExceedsBalance => 5001,
            Self::ArithmeticOverflow { .. } => 9001,
            Self::ArithmeticUnderflow { .. } => 9002,
            Self::AllocationOutOfRange { .. } => 9003,
            Self::ConservationViolated => 9004,
        }
    }

    /// The zero-based index of the step that caused the error, if any.
    pub const fn step_index(&self) -> Option<usize> {
        match self {
            Self::ParameterMissing { step }
            | Self::ParameterNotPermitted { step }
            | Self::ParameterOutOfRange { step } => Some(*step),
            Self::ArithmeticOverflow { step }
            | Self::ArithmeticUnderflow { step }
            | Self::AllocationOutOfRange { step } => *step,
            Self::StepCountOutOfRange
            | Self::BalanceSumOverflow
            | Self::DebitZero
            | Self::DebitExceedsBalance
            | Self::ConservationViolated => None,
        }
    }
}

/// Writes the identifier only.
impl fmt::Display for Error {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(self.id())
    }
}

impl core::error::Error for Error {}

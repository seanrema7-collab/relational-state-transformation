use super::{Error, Step};

/// The denominator of `scale`, and its largest permitted parameter.
pub const SCALE_DENOMINATOR: u64 = 10_000;

/// The seven V1 operators.
///
/// `q` is the pipeline value, `p` the parameter, `d` the debit, and `b` and
/// `c` the opening balances. `⊖` is saturating subtraction.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum Operator {
    /// `q' = floor(q × p / 10000)`, with `p` from 0 to 10000.
    Scale,
    /// `q' = min(q, p ⊖ b)`
    FillTo,
    /// `q' = min(q, p)`
    Cap,
    /// `q' = max(q, min(p, d))`
    Floor,
    /// `q' = q ⊖ p`
    Subtract,
    /// `q' = d − q`. Takes no parameter.
    Complement,
    /// `q' = min(q, d ⊖ (p ⊖ c))`
    ReserveC,
}

impl Operator {
    /// Every operator, in specification order.
    pub const ALL: [Self; 7] = [
        Self::Scale,
        Self::FillTo,
        Self::Cap,
        Self::Floor,
        Self::Subtract,
        Self::Complement,
        Self::ReserveC,
    ];

    /// The name used in the specification.
    pub const fn name(self) -> &'static str {
        match self {
            Self::Scale => "scale",
            Self::FillTo => "fillTo",
            Self::Cap => "cap",
            Self::Floor => "floor",
            Self::Subtract => "subtract",
            Self::Complement => "complement",
            Self::ReserveC => "reserveC",
        }
    }
}

/// Values that stay fixed for the whole pipeline.
#[derive(Debug, Clone, Copy)]
pub(super) struct Context {
    pub d: u64,
    pub b: u64,
    pub c: u64,
}

/// An operator whose parameter has been checked for presence and bounds.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) enum Checked {
    Scale(u64),
    FillTo(u64),
    Cap(u64),
    Floor(u64),
    Subtract(u64),
    Complement,
    ReserveC(u64),
}

impl Checked {
    /// AV-11 for one step.
    pub fn from_step(step: Step, index: usize) -> Result<Self, Error> {
        let required = step
            .parameter
            .ok_or(Error::ParameterMissing { step: index });
        Ok(match step.operator {
            Operator::Scale => {
                let p = required?;
                if p > SCALE_DENOMINATOR {
                    return Err(Error::ParameterOutOfRange { step: index });
                }
                Self::Scale(p)
            }
            Operator::FillTo => Self::FillTo(required?),
            Operator::Cap => Self::Cap(required?),
            Operator::Floor => Self::Floor(required?),
            Operator::Subtract => Self::Subtract(required?),
            Operator::Complement => match step.parameter {
                None => Self::Complement,
                Some(_) => return Err(Error::ParameterNotPermitted { step: index }),
            },
            Operator::ReserveC => Self::ReserveC(required?),
        })
    }

    /// Applies the formula, then checks `0 ≤ q' ≤ d` (AV-12).
    pub fn apply(self, q: u64, ctx: Context, index: usize) -> Result<u64, Error> {
        let Context { d, b, c } = ctx;
        let next = match self {
            Self::Scale(p) => scale(q, p).ok_or(Error::ArithmeticOverflow { step: Some(index) })?,
            Self::FillTo(p) => q.min(p.saturating_sub(b)),
            Self::Cap(p) => q.min(p),
            Self::Floor(p) => q.max(p.min(d)),
            Self::Subtract(p) => q.saturating_sub(p),
            Self::Complement => d
                .checked_sub(q)
                .ok_or(Error::ArithmeticUnderflow { step: Some(index) })?,
            Self::ReserveC(p) => q.min(d.saturating_sub(p.saturating_sub(c))),
        };
        if next > d {
            return Err(Error::AllocationOutOfRange { step: Some(index) });
        }
        Ok(next)
    }
}

/// `floor(q × p / 10000)`, with a product wide enough for any inputs (AV-10).
fn scale(q: u64, p: u64) -> Option<u64> {
    let product = u128::from(q).checked_mul(u128::from(p))?;
    let quotient = product.checked_div(u128::from(SCALE_DENOMINATOR))?;
    u64::try_from(quotient).ok()
}

#[cfg(test)]
mod tests {
    use super::Checked::*;
    use super::*;

    const MAX: u64 = u64::MAX;

    fn apply(op: Checked, q: u64, d: u64, b: u64, c: u64) -> u64 {
        op.apply(q, Context { d, b, c }, 0).unwrap()
    }

    #[test]
    fn scale_rounds_down() {
        assert_eq!(apply(Scale(8000), 15, 15, 0, 0), 12);
        assert_eq!(apply(Scale(5000), 15, 15, 0, 0), 7);
        assert_eq!(apply(Scale(9999), 1, 1, 0, 0), 0);
        assert_eq!(apply(Scale(0), 15, 15, 0, 0), 0);
        assert_eq!(apply(Scale(10_000), 15, 15, 0, 0), 15);
    }

    #[test]
    fn scale_is_exact_when_the_product_exceeds_u64() {
        assert_eq!(apply(Scale(10_000), MAX, MAX, 0, 0), MAX);
        // floor((2^64 − 1) × 9999 / 10000) = (2^64 − 1) − ceil((2^64 − 1) / 10000)
        assert_eq!(
            apply(Scale(9999), MAX, MAX, 0, 0),
            MAX - 1_844_674_407_370_956
        );
    }

    #[test]
    fn fill_to_limits_b() {
        assert_eq!(apply(FillTo(35), 15, 15, 30, 0), 5);
        assert_eq!(apply(FillTo(100), 15, 15, 30, 0), 15);
        assert_eq!(apply(FillTo(30), 15, 15, 30, 0), 0);
        assert_eq!(apply(FillTo(29), 15, 15, 30, 0), 0);
    }

    #[test]
    fn cap_takes_the_smaller() {
        assert_eq!(apply(Cap(10), 12, 15, 0, 0), 10);
        assert_eq!(apply(Cap(12), 12, 15, 0, 0), 12);
        assert_eq!(apply(Cap(MAX), 12, 15, 0, 0), 12);
        assert_eq!(apply(Cap(0), 12, 15, 0, 0), 0);
    }

    #[test]
    fn floor_takes_the_larger_but_never_exceeds_d() {
        assert_eq!(apply(Floor(12), 5, 15, 0, 0), 12);
        assert_eq!(apply(Floor(3), 5, 15, 0, 0), 5);
        assert_eq!(apply(Floor(16), 5, 15, 0, 0), 15);
        assert_eq!(apply(Floor(MAX), 0, 15, 0, 0), 15);
    }

    #[test]
    fn subtract_saturates_at_zero() {
        assert_eq!(apply(Subtract(4), 12, 15, 0, 0), 8);
        assert_eq!(apply(Subtract(12), 12, 15, 0, 0), 0);
        assert_eq!(apply(Subtract(MAX), 12, 15, 0, 0), 0);
    }

    #[test]
    fn complement_reflects_within_d() {
        assert_eq!(apply(Complement, 0, 15, 0, 0), 15);
        assert_eq!(apply(Complement, 5, 15, 0, 0), 10);
        assert_eq!(apply(Complement, 15, 15, 0, 0), 0);
    }

    #[test]
    fn reserve_c_protects_c() {
        assert_eq!(apply(ReserveC(20), 15, 15, 0, 10), 5);
        assert_eq!(apply(ReserveC(10), 15, 15, 0, 10), 15);
        assert_eq!(apply(ReserveC(0), 15, 15, 0, 10), 15);
        assert_eq!(apply(ReserveC(25), 15, 15, 0, 10), 0);
        assert_eq!(apply(ReserveC(MAX), 15, 15, 0, 10), 0);
    }

    // The next tests bypass parameter validation to prove that the defensive
    // checks work. Valid rules cannot reach them.

    #[test]
    fn an_out_of_range_value_is_rejected_at_its_own_step() {
        let ctx = Context { d: 15, b: 0, c: 0 };
        assert_eq!(
            Scale(20_000).apply(15, ctx, 3),
            Err(Error::AllocationOutOfRange { step: Some(3) })
        );
    }

    #[test]
    fn complement_reports_underflow() {
        let ctx = Context { d: 15, b: 0, c: 0 };
        assert_eq!(
            Complement.apply(16, ctx, 2),
            Err(Error::ArithmeticUnderflow { step: Some(2) })
        );
    }

    #[test]
    fn scale_reports_overflow() {
        let ctx = Context { d: MAX, b: 0, c: 0 };
        assert_eq!(
            Scale(MAX).apply(MAX, ctx, 1),
            Err(Error::ArithmeticOverflow { step: Some(1) })
        );
    }
}

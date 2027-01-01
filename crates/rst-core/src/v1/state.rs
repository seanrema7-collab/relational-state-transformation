use super::Error;

/// The three V1 balances, in base units of one mint.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub struct State {
    /// Balance of A, which is debited.
    pub a: u64,
    /// Balance of B, which receives `q`.
    pub b: u64,
    /// Balance of C, which receives `d − q`.
    pub c: u64,
}

impl State {
    /// `a + b + c`, or `None` if it does not fit in `u64`.
    pub const fn total(&self) -> Option<u64> {
        match self.a.checked_add(self.b) {
            Some(ab) => ab.checked_add(self.c),
            None => None,
        }
    }

    /// Validation stages 3 to 5 (AV-1, AV-2, AV-3), in that order.
    pub(super) fn validate_debit(&self, d: u64) -> Result<(), Error> {
        if self.total().is_none() {
            return Err(Error::BalanceSumOverflow);
        }
        if d == 0 {
            return Err(Error::DebitZero);
        }
        if d > self.a {
            return Err(Error::DebitExceedsBalance);
        }
        Ok(())
    }

    /// `(a − d, b + q, c + d − q)`, with AV-4, AV-6 and AV-7.
    pub(super) fn transition(&self, d: u64, q: u64) -> Result<Self, Error> {
        const OVERFLOW: Error = Error::ArithmeticOverflow { step: None };
        const UNDERFLOW: Error = Error::ArithmeticUnderflow { step: None };

        if q > d {
            return Err(Error::AllocationOutOfRange { step: None });
        }
        let remainder = d.checked_sub(q).ok_or(UNDERFLOW)?;
        let closing = Self {
            a: self.a.checked_sub(d).ok_or(UNDERFLOW)?,
            b: self.b.checked_add(q).ok_or(OVERFLOW)?,
            c: self.c.checked_add(remainder).ok_or(OVERFLOW)?,
        };
        self.check_conserved(&closing)?;
        Ok(closing)
    }

    fn check_conserved(&self, closing: &Self) -> Result<(), Error> {
        match (self.total(), closing.total()) {
            (Some(before), Some(after)) if before == after => Ok(()),
            _ => Err(Error::ConservationViolated),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const S: State = State {
        a: 60,
        b: 30,
        c: 10,
    };

    #[test]
    fn transition_boundaries() {
        assert_eq!(
            S.transition(15, 0),
            Ok(State {
                a: 45,
                b: 30,
                c: 25
            })
        );
        assert_eq!(
            S.transition(15, 15),
            Ok(State {
                a: 45,
                b: 45,
                c: 10
            })
        );
        assert_eq!(S.transition(60, 20), Ok(State { a: 0, b: 50, c: 50 }));
    }

    #[test]
    fn transition_faults_are_reported() {
        assert_eq!(
            S.transition(15, 16),
            Err(Error::AllocationOutOfRange { step: None })
        );
        assert_eq!(
            S.transition(61, 0),
            Err(Error::ArithmeticUnderflow { step: None })
        );
        let full_b = State {
            a: 1,
            b: u64::MAX,
            c: 0,
        };
        assert_eq!(
            full_b.transition(1, 1),
            Err(Error::ArithmeticOverflow { step: None })
        );
        let full_c = State {
            a: 1,
            b: 0,
            c: u64::MAX,
        };
        assert_eq!(
            full_c.transition(1, 0),
            Err(Error::ArithmeticOverflow { step: None })
        );
    }

    #[test]
    fn conservation_check_detects_any_difference() {
        assert_eq!(
            S.check_conserved(&State {
                a: 45,
                b: 40,
                c: 15
            }),
            Ok(())
        );
        for closing in [
            State {
                a: 45,
                b: 40,
                c: 14,
            },
            State {
                a: 45,
                b: 40,
                c: 16,
            },
            State {
                a: u64::MAX,
                b: 1,
                c: 0,
            },
        ] {
            assert_eq!(
                S.check_conserved(&closing),
                Err(Error::ConservationViolated)
            );
        }
    }

    #[test]
    fn total_detects_overflow_in_either_addition() {
        assert_eq!(
            State {
                a: u64::MAX,
                b: 0,
                c: 0
            }
            .total(),
            Some(u64::MAX)
        );
        assert_eq!(
            State {
                a: u64::MAX,
                b: 1,
                c: 0
            }
            .total(),
            None
        );
        assert_eq!(
            State {
                a: u64::MAX - 1,
                b: 1,
                c: 1
            }
            .total(),
            None
        );
    }
}

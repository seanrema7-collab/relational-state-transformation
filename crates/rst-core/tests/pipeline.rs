//! Specification examples, step limits, error precedence and an exhaustive
//! check of small inputs.

mod common;

use common::assert_matches_reference;
use rst_core::v1::{Error, Operator::*, Rule, State, Step, MAX_STEPS};

const S: State = State {
    a: 60,
    b: 30,
    c: 10,
};

fn run(steps: &[Step], s: State, d: u64) -> Result<(Vec<u64>, State), Error> {
    let outcome = Rule::new(steps)?.execute(&s, d)?;
    Ok((outcome.trace().to_vec(), outcome.state()))
}

#[test]
fn recovered_worked_example() {
    assert_eq!(
        run(&[Step::new(Scale, 8000), Step::new(Cap, 10)], S, 15),
        Ok((
            vec![15, 12, 10],
            State {
                a: 45,
                b: 40,
                c: 15
            }
        ))
    );
}

#[test]
fn recovered_ordering_example() {
    assert_eq!(
        run(&[Step::new(Cap, 10), Step::new(Scale, 8000)], S, 15),
        Ok((
            vec![15, 10, 8],
            State {
                a: 45,
                b: 38,
                c: 17
            }
        ))
    );
}

#[test]
fn steps_are_never_merged_or_removed() {
    // An adjacent pair of complements, and steps that change nothing.
    let steps = [
        Step::complement(),
        Step::complement(),
        Step::new(Scale, 10_000),
        Step::new(Subtract, 0),
    ];
    let rule = Rule::new(&steps).unwrap();
    assert_eq!(rule.steps(), steps);
    assert_eq!(rule.execute(&S, 15).unwrap().trace(), [15, 0, 15, 15, 15]);

    // Repeated scaling rounds at every step; one combined scale would give 3.
    let twice = [Step::new(Scale, 7000); 2];
    assert_eq!(run(&twice, S, 7).unwrap().0, [7, 4, 2]);
}

#[test]
fn step_count_limits() {
    for n in 0..=MAX_STEPS + 2 {
        let result = run(&vec![Step::new(Cap, 1); n], S, 15);
        if (1..=MAX_STEPS).contains(&n) {
            assert_eq!(result.unwrap().0.len(), n + 1);
        } else {
            assert_eq!(result, Err(Error::StepCountOutOfRange));
        }
    }
}

#[test]
fn errors_follow_the_approved_order() {
    // Start with every error present, then fix one at a time.
    let max = u64::MAX;
    let overflowing = State {
        a: 1,
        b: max,
        c: max,
    };
    let bad = Step::new(Scale, 10_001);
    let ok = Step::new(Cap, 1);

    assert_eq!(
        run(&[bad; 9], overflowing, 0),
        Err(Error::StepCountOutOfRange)
    );
    assert_eq!(
        run(&[bad], overflowing, 0),
        Err(Error::ParameterOutOfRange { step: 0 })
    );
    assert_eq!(run(&[ok], overflowing, 0), Err(Error::BalanceSumOverflow));
    assert_eq!(run(&[ok], overflowing, 2), Err(Error::BalanceSumOverflow));
    assert_eq!(
        run(&[ok], State { a: 1, b: 0, c: 0 }, 0),
        Err(Error::DebitZero)
    );
    assert_eq!(
        run(&[ok], State { a: 1, b: 0, c: 0 }, 2),
        Err(Error::DebitExceedsBalance)
    );
    assert!(run(&[ok], State { a: 1, b: 0, c: 0 }, 1).is_ok());
}

#[test]
fn the_first_invalid_step_is_reported() {
    let ok = Step::new(Cap, 1);
    let invalid = [
        (
            Step::new(Scale, 10_001),
            Error::ParameterOutOfRange { step: 2 },
        ),
        (
            Step::new(Complement, 0),
            Error::ParameterNotPermitted { step: 2 },
        ),
        (
            Step {
                operator: Floor,
                parameter: None,
            },
            Error::ParameterMissing { step: 2 },
        ),
    ];
    for (first, expected) in invalid {
        for (second, _) in invalid {
            assert_eq!(Rule::new(&[ok, ok, first, second]), Err(expected));
        }
    }
}

#[test]
fn every_operator_except_complement_requires_a_parameter() {
    for operator in rst_core::v1::Operator::ALL {
        let absent = Rule::new(&[Step {
            operator,
            parameter: None,
        }]);
        let present = Rule::new(&[Step::new(operator, 0)]);
        if operator == Complement {
            assert!(absent.is_ok());
            assert_eq!(present, Err(Error::ParameterNotPermitted { step: 0 }));
        } else {
            assert_eq!(absent, Err(Error::ParameterMissing { step: 0 }));
            assert!(present.is_ok());
        }
    }
}

/// Every pipeline of up to three steps drawn from representative parameters,
/// over small balances and debits.
#[test]
fn small_inputs_exhaustively() {
    let mut choices = vec![Step::complement()];
    for p in [0, 1, 3333, 5000, 9999, 10_000] {
        choices.push(Step::new(Scale, p));
    }
    for operator in [FillTo, Cap, Floor, Subtract, ReserveC] {
        for p in [0, 1, 3, 6, u64::MAX] {
            choices.push(Step::new(operator, p));
        }
    }

    let mut inputs = Vec::new();
    for a in [1, 2, 5] {
        for b in [0, 2] {
            for c in [0, 2] {
                for d in 1..=a {
                    inputs.push((State { a, b, c }, d));
                }
            }
        }
    }

    for (s, d) in &inputs {
        for x in &choices {
            assert_matches_reference(&[*x], s, *d);
            for y in &choices {
                assert_matches_reference(&[*x, *y], s, *d);
                for z in &choices {
                    assert_matches_reference(&[*x, *y, *z], s, *d);
                }
            }
        }
    }
}

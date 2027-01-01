//! Randomised properties over the full `u64` range.

mod common;

use common::assert_matches_reference;
use proptest::prelude::*;
use rst_core::v1::{Error, Operator, Rule, State, Step, MAX_STEPS};

/// Favours small values and both ends of the range.
fn amount() -> impl Strategy<Value = u64> {
    prop_oneof![
        3 => 0..=50u64,
        2 => any::<u64>(),
        1 => u64::MAX - 50..=u64::MAX,
    ]
}

/// A state whose total fits in `u64`, with a valid debit.
fn valid_input() -> impl Strategy<Value = (State, u64)> {
    (amount(), amount(), amount(), amount()).prop_map(|(a, b, c, d)| {
        let a = a.max(1);
        let b = b.min(u64::MAX - a);
        let c = c.min(u64::MAX - a - b);
        (State { a, b, c }, if d == 0 || d > a { a } else { d })
    })
}

fn valid_step() -> impl Strategy<Value = Step> {
    (
        prop::sample::select(Operator::ALL.to_vec()),
        amount(),
        0..=10_000u64,
    )
        .prop_map(|(operator, p, ratio)| match operator {
            Operator::Complement => Step::complement(),
            Operator::Scale => Step::new(operator, ratio),
            _ => Step::new(operator, p),
        })
}

fn any_step() -> impl Strategy<Value = Step> {
    let parameter = prop_oneof![
        Just(None),
        (0..=10_001u64).prop_map(Some),
        amount().prop_map(Some)
    ];
    (prop::sample::select(Operator::ALL.to_vec()), parameter).prop_map(|(operator, parameter)| {
        Step {
            operator,
            parameter,
        }
    })
}

/// The expected validation error, written from `docs/spec/v1-errors.md`.
fn expected_error(steps: &[Step], s: &State, d: u64) -> Option<Error> {
    if !(1..=8).contains(&steps.len()) {
        return Some(Error::StepCountOutOfRange);
    }
    for (step, s) in steps.iter().enumerate() {
        match (s.operator, s.parameter) {
            (Operator::Complement, Some(_)) => return Some(Error::ParameterNotPermitted { step }),
            (Operator::Complement, None) => {}
            (_, None) => return Some(Error::ParameterMissing { step }),
            (Operator::Scale, Some(p)) if p > 10_000 => {
                return Some(Error::ParameterOutOfRange { step })
            }
            _ => {}
        }
    }
    if u128::from(s.a) + u128::from(s.b) + u128::from(s.c) > u128::from(u64::MAX) {
        Some(Error::BalanceSumOverflow)
    } else if d == 0 {
        Some(Error::DebitZero)
    } else if d > s.a {
        Some(Error::DebitExceedsBalance)
    } else {
        None
    }
}

proptest! {
    #![proptest_config(ProptestConfig { cases: 20_000, failure_persistence: None, ..ProptestConfig::default() })]

    /// Exact agreement with the formulas, plus conservation, the allocation
    /// invariant and an unmodified opening state.
    #[test]
    fn valid_inputs_match_the_reference(
        (s, d) in valid_input(),
        steps in prop::collection::vec(valid_step(), 1..=MAX_STEPS),
    ) {
        assert_matches_reference(&steps, &s, d);
    }

    /// Arbitrary input gives exactly the documented error, or succeeds.
    #[test]
    fn arbitrary_inputs_give_the_documented_result(
        a in amount(), b in amount(), c in amount(), d in amount(),
        steps in prop::collection::vec(any_step(), 0..=MAX_STEPS + 1),
    ) {
        let s = State { a, b, c };
        let result = Rule::new(&steps).and_then(|rule| rule.execute(&s, d));
        prop_assert_eq!(result.as_ref().err().copied(), expected_error(&steps, &s, d));
        prop_assert_eq!(s, State { a, b, c });
    }

    #[test]
    fn execution_is_repeatable(
        (s, d) in valid_input(),
        steps in prop::collection::vec(valid_step(), 1..=MAX_STEPS),
    ) {
        let rule = Rule::new(&steps).unwrap();
        prop_assert_eq!(rule.steps(), &steps[..]);
        prop_assert_eq!(rule.execute(&s, d), rule.execute(&s, d));
        prop_assert_eq!(Rule::new(&steps).unwrap().execute(&s, d), rule.execute(&s, d));
    }

    #[test]
    fn adjacent_complements_restore_the_value(
        (s, d) in valid_input(),
        steps in prop::collection::vec(valid_step(), 1..=MAX_STEPS - 2),
    ) {
        let before = Rule::new(&steps).unwrap().execute(&s, d).unwrap();
        let mut longer = steps;
        longer.extend([Step::complement(), Step::complement()]);
        let after = Rule::new(&longer).unwrap().execute(&s, d).unwrap();
        prop_assert_eq!(before.state(), after.state());
    }

    /// Only `floor` and `complement` can raise the pipeline value.
    #[test]
    fn only_floor_and_complement_increase_q(
        (s, d) in valid_input(),
        steps in prop::collection::vec(valid_step(), 1..=MAX_STEPS),
    ) {
        let outcome = Rule::new(&steps).unwrap().execute(&s, d).unwrap();
        for (pair, step) in outcome.trace().windows(2).zip(&steps) {
            if !matches!(step.operator, Operator::Floor | Operator::Complement) {
                prop_assert!(pair[1] <= pair[0]);
            }
        }
    }

    /// The balance limits given for `fillTo` and `reserveC` as a final step.
    #[test]
    fn final_fill_to_and_reserve_c_hold(
        (s, d) in valid_input(),
        steps in prop::collection::vec(valid_step(), 0..MAX_STEPS),
        p in amount(),
    ) {
        let finish = |operator| {
            let mut all = steps.clone();
            all.push(Step::new(operator, p));
            Rule::new(&all).unwrap().execute(&s, d).unwrap().state()
        };
        prop_assert!(finish(Operator::FillTo).b <= s.b.max(p));
        prop_assert!(finish(Operator::ReserveC).c >= p.min(s.c + d));
    }
}

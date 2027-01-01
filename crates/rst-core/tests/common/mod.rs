//! A literal transcription of the V1 formulas in `i128`, used to check the
//! engine. It favours resemblance to the specification over efficiency.
#![allow(dead_code)]

use rst_core::v1::{Operator, State, Step};

/// `x ⊖ y`
fn monus(x: i128, y: i128) -> i128 {
    (x - y).max(0)
}

/// Returns the pipeline values and closing balances of a valid input.
pub fn reference(steps: &[Step], s: &State, d: u64) -> (Vec<i128>, [i128; 3]) {
    let (a, b, c, d) = (
        i128::from(s.a),
        i128::from(s.b),
        i128::from(s.c),
        i128::from(d),
    );
    let mut trace = vec![d];
    for step in steps {
        let q = *trace.last().unwrap();
        let p = i128::from(step.parameter.unwrap_or(0));
        trace.push(match step.operator {
            Operator::Scale => (q * p).div_euclid(10_000),
            Operator::FillTo => q.min(monus(p, b)),
            Operator::Cap => q.min(p),
            Operator::Floor => q.max(p.min(d)),
            Operator::Subtract => monus(q, p),
            Operator::Complement => d - q,
            Operator::ReserveC => q.min(monus(d, monus(p, c))),
        });
    }
    let q = *trace.last().unwrap();
    (trace, [a - d, b + q, c + d - q])
}

/// Asserts that the engine matches the reference and every V1 invariant.
pub fn assert_matches_reference(steps: &[Step], s: &State, d: u64) {
    let opening = *s;
    let outcome = rst_core::v1::Rule::new(steps)
        .and_then(|rule| rule.execute(s, d))
        .unwrap_or_else(|e| panic!("{e} for {steps:?} {s:?} d={d}"));
    let (trace, closing) = reference(steps, s, d);
    let actual: Vec<i128> = outcome.trace().iter().map(|q| i128::from(*q)).collect();
    let out = outcome.state();

    assert_eq!(actual, trace, "{steps:?} {s:?} d={d}");
    assert_eq!([out.a, out.b, out.c].map(i128::from), closing);
    assert_eq!(Some(&outcome.q()), outcome.trace().last());
    assert!(outcome.trace().iter().all(|q| *q <= d));
    assert_eq!(out.total(), s.total());
    assert_eq!(*s, opening);
}

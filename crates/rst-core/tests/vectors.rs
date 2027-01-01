//! Runs the shared vectors in `tests/vectors/v1`.

use rst_core::v1::{Operator, Rule, State, Step};
use serde::Deserialize;

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct File {
    format: String,
    version: u32,
    vectors: Vec<Vector>,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct Vector {
    name: String,
    input: Input,
    expected: Expected,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct Input {
    state: Balances,
    debit: String,
    steps: Vec<RawStep>,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct Balances {
    a: String,
    b: String,
    c: String,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct RawStep {
    operator: String,
    parameter: Option<String>,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
enum Expected {
    Ok(Success),
    Error(Failure),
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct Success {
    trace: Vec<String>,
    q: String,
    state: Balances,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields, rename_all = "camelCase")]
struct Failure {
    id: String,
    step_index: Option<usize>,
}

fn number(text: &str) -> u64 {
    text.parse().unwrap()
}

fn state(raw: &Balances) -> State {
    State {
        a: number(&raw.a),
        b: number(&raw.b),
        c: number(&raw.c),
    }
}

fn step(raw: &RawStep) -> Step {
    let operator = *Operator::ALL
        .iter()
        .find(|o| o.name() == raw.operator)
        .unwrap();
    Step {
        operator,
        parameter: raw.parameter.as_deref().map(number),
    }
}

fn check(text: &str, expected_count: usize) {
    let file: File = serde_json::from_str(text).unwrap();
    assert_eq!(file.format, "rst-v1-test-vectors");
    assert_eq!(file.version, 1);
    assert_eq!(file.vectors.len(), expected_count);

    for v in &file.vectors {
        let steps: Vec<Step> = v.input.steps.iter().map(step).collect();
        let result = Rule::new(&steps)
            .and_then(|rule| rule.execute(&state(&v.input.state), number(&v.input.debit)));
        match (&v.expected, result) {
            (Expected::Ok(want), Ok(got)) => {
                let trace: Vec<u64> = want.trace.iter().map(|q| number(q)).collect();
                assert_eq!(got.trace(), trace, "{}", v.name);
                assert_eq!(got.q(), number(&want.q), "{}", v.name);
                assert_eq!(got.state(), state(&want.state), "{}", v.name);
            }
            (Expected::Error(want), Err(got)) => {
                assert_eq!(got.id(), want.id, "{}", v.name);
                assert_eq!(got.step_index(), want.step_index, "{}", v.name);
            }
            (_, result) => panic!("{}: unexpected {result:?}", v.name),
        }
    }
}

#[test]
fn curated_vectors() {
    check(include_str!("../../../tests/vectors/v1/curated.json"), 78);
}

#[test]
fn generated_vectors() {
    check(
        include_str!("../../../tests/vectors/v1/generated.json"),
        256,
    );
}

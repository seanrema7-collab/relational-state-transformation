//! The Rust errors must match `docs/spec/v1-errors.json` exactly.

use rst_core::v1::Error;
use serde::Deserialize;

#[derive(Deserialize)]
struct Catalogue {
    version: u32,
    errors: Vec<Entry>,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct Entry {
    id: String,
    code: u32,
    stage: u32,
    step_index: String,
}

fn all() -> Vec<Error> {
    let step = 3;
    vec![
        Error::StepCountOutOfRange,
        Error::ParameterMissing { step },
        Error::ParameterNotPermitted { step },
        Error::ParameterOutOfRange { step },
        Error::BalanceSumOverflow,
        Error::DebitZero,
        Error::DebitExceedsBalance,
        Error::ArithmeticOverflow { step: Some(step) },
        Error::ArithmeticUnderflow { step: Some(step) },
        Error::AllocationOutOfRange { step: Some(step) },
        Error::ConservationViolated,
    ]
}

#[test]
fn rust_errors_match_the_catalogue() {
    let catalogue: Catalogue =
        serde_json::from_str(include_str!("../../../docs/spec/v1-errors.json")).unwrap();
    assert_eq!(catalogue.version, 1);

    let errors = all();
    assert_eq!(errors.len(), catalogue.errors.len());
    for (error, entry) in errors.iter().zip(&catalogue.errors) {
        assert_eq!(error.id(), entry.id);
        assert_eq!(error.code(), entry.code);
        assert_eq!(error.to_string(), entry.id);
        assert_eq!(
            error.step_index().is_some(),
            entry.step_index != "never",
            "{}",
            entry.id
        );
        let leading_digit = if entry.stage == 6 { 9 } else { entry.stage };
        assert_eq!(entry.code / 1000, leading_digit);
    }
    for pair in catalogue.errors.windows(2) {
        assert!(
            pair[0].code < pair[1].code,
            "codes must be unique and ordered"
        );
    }
}

#[test]
fn the_document_lists_every_catalogue_entry() {
    let document = include_str!("../../../docs/spec/v1-errors.md");
    for error in all() {
        let row = format!("| `{}` | {} |", error.id(), error.code());
        assert!(document.contains(&row), "missing {row}");
    }
}

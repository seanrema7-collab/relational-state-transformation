//! Runs comparison cases through the Rust engine.
//!
//! Usage: `rst-compare-runner CASES RESULTS`. Writes one line per case.

mod source;

use std::panic::{catch_unwind, set_hook};

fn number(text: &str) -> u64 {
    text.parse().unwrap_or_else(|_| fail(text))
}

fn fail(text: &str) -> ! {
    eprintln!("malformed case: {text}");
    std::process::exit(2)
}

/// Runs code against one of the two builds, which have identical but distinct
/// types.
macro_rules! build {
    ($name:ident, $($path:tt)+) => {
        mod $name {
            use super::{fail, number};
            use std::fmt::Write as _;
            use $($path)+::{Error, Operator, Rule, State, Step};

            pub fn step(text: &str) -> Step {
                let (name, parameter) = text.split_once(':').unwrap_or_else(|| fail(text));
                let operator = match name {
                    "scale" => Operator::Scale,
                    "fillTo" => Operator::FillTo,
                    "cap" => Operator::Cap,
                    "floor" => Operator::Floor,
                    "subtract" => Operator::Subtract,
                    "complement" => Operator::Complement,
                    "reserveC" => Operator::ReserveC,
                    _ => fail(text),
                };
                let parameter = if parameter == "-" { None } else { Some(number(parameter)) };
                Step { operator, parameter }
            }

            pub fn error(e: Error) -> String {
                let index = e.step_index().map_or("-".into(), |i| i.to_string());
                format!("err {} {} {index}", e.id(), e.code())
            }

            pub fn execute(rule: Result<Rule, Error>, state: State, d: u64) -> String {
                match rule.and_then(|r| r.execute(&state, d)) {
                    Err(e) => error(e),
                    Ok(o) => {
                        let s = o.state();
                        let mut line = format!("ok {} {} {} {}", s.a, s.b, s.c, o.q());
                        for q in o.trace() {
                            write!(line, " {q}").unwrap();
                        }
                        line
                    }
                }
            }

            pub fn rule_case(f: &[&str]) -> String {
                let steps: Vec<Step> = f[4..].iter().map(|s| step(s)).collect();
                let state = State { a: number(f[0]), b: number(f[1]), c: number(f[2]) };
                execute(Rule::new(&steps), state, number(f[3]))
            }
        }
    };
}

build!(published, rst_core::v1);
build!(included, crate::source);

fn run(line: &str) -> String {
    let fields: Vec<&str> = line.split(' ').collect();
    let f = &fields[1..];
    match fields[0] {
        "R" => {
            let (a, b) = (published::rule_case(f), included::rule_case(f));
            if a == b {
                a
            } else {
                format!("builds-differ [{a}] [{b}]")
            }
        }
        "C" => {
            let steps: Vec<source::Step> = f[5..].iter().map(|s| included::step(s)).collect();
            let slots: [source::Step; source::MAX_STEPS] =
                steps.try_into().unwrap_or_else(|_| fail(line));
            let rule = source::Rule::corrupted(slots, number(f[4]) as usize);
            let state = source::State {
                a: number(f[0]),
                b: number(f[1]),
                c: number(f[2]),
            };
            included::execute(Ok(rule), state, number(f[3]))
        }
        "A" => {
            let step = included::step(f[5]);
            let context = (number(f[0]), number(f[1]), number(f[2]));
            let index = number(f[4]) as usize;
            match source::apply(
                step.operator,
                step.parameter.unwrap_or(0),
                context,
                number(f[3]),
                index,
            ) {
                Ok(q) => format!("ok {q}"),
                Err(e) => included::error(e),
            }
        }
        "T" => {
            let state = source::State {
                a: number(f[0]),
                b: number(f[1]),
                c: number(f[2]),
            };
            match source::transition(state, number(f[3]), number(f[4])) {
                Ok(s) => format!("ok {} {} {}", s.a, s.b, s.c),
                Err(e) => included::error(e),
            }
        }
        "K" => {
            let state = |f: &[&str]| source::State {
                a: number(f[0]),
                b: number(f[1]),
                c: number(f[2]),
            };
            match source::check_conserved(state(f), state(&f[3..])) {
                Ok(()) => "ok".into(),
                Err(e) => included::error(e),
            }
        }
        _ => fail(line),
    }
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    let [_, cases, results] = &args[..] else {
        fail("usage: CASES RESULTS")
    };
    set_hook(Box::new(|_| {}));
    let mut out = String::new();
    for line in std::fs::read_to_string(cases).expect("read cases").lines() {
        out += &catch_unwind(|| run(line)).unwrap_or_else(|_| "panic".into());
        out.push('\n');
    }
    std::fs::write(results, out).expect("write results");
}

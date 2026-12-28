use std::ffi::OsStr;
use std::process::{Command, Output};

fn run(args: &[impl AsRef<OsStr>]) -> Output {
    Command::new(env!("CARGO_BIN_EXE_t4a"))
        .args(args)
        .output()
        .expect("run the built t4a binary")
}

#[test]
fn help_describes_the_available_options() {
    let output = run(&["--help"]);
    assert!(output.status.success());
    assert!(output.stderr.is_empty());
    let help = std::str::from_utf8(&output.stdout).unwrap();
    for term in ["Trust4Agents", "t4a", "--help", "--version"] {
        assert!(help.contains(term), "missing {term}");
    }
    assert_eq!(output, run(&["-h"]));
}

#[test]
fn version_matches_the_package() {
    let output = run(&["--version"]);
    assert!(output.status.success());
    assert!(output.stderr.is_empty());
    assert_eq!(
        output.stdout,
        concat!("t4a ", env!("CARGO_PKG_VERSION"), "\n").as_bytes()
    );
    assert_eq!(output, run(&["-V"]));
}

fn assert_usage_error(output: Output) {
    assert_eq!(output.status.code(), Some(2));
    assert!(output.stdout.is_empty());
    let error = std::str::from_utf8(&output.stderr).unwrap();
    assert!(error.contains("t4a --help"));
    assert!(!error.contains("private-value"));
}

#[test]
fn missing_unknown_and_extra_arguments_are_usage_errors() {
    for args in [
        &[][..],
        &[""],
        &["--private-value"],
        &["audit"],
        &["--version", "private-value"],
        &["--help", "--version"],
    ] {
        assert_usage_error(run(args));
    }
}

#[cfg(unix)]
#[test]
fn non_utf8_arguments_are_usage_errors() {
    use std::os::unix::ffi::OsStrExt;
    assert_usage_error(run(&[OsStr::from_bytes(b"\xff")]));
}

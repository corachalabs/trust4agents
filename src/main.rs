use std::ffi::OsStr;
use std::io::{self, Write};
use std::process::ExitCode;

const HELP: &str = "\
Trust4Agents (t4a)

This development build only reports help and version information.
Skill auditing is not yet available.

Usage: t4a <option>

  -h, --help       Show this help
  -V, --version    Show the version";

fn main() -> io::Result<ExitCode> {
    let mut args = std::env::args_os().skip(1);
    let first = args.next();
    let message = match (first.as_deref().and_then(OsStr::to_str), args.next()) {
        (Some("-h" | "--help"), None) => HELP,
        (Some("-V" | "--version"), None) => concat!("t4a ", env!("CARGO_PKG_VERSION")),
        _ => {
            writeln!(io::stderr(), "t4a: expected one option. Try 't4a --help'.")?;
            return Ok(ExitCode::from(2));
        }
    };

    writeln!(io::stdout(), "{message}")?;
    Ok(ExitCode::SUCCESS)
}

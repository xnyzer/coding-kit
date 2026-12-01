//! Sample entry point — replace with the project's real code.

#[expect(clippy::print_stdout, reason = "the program's output goes to stdout")]
fn main() {
    println!("{}", greet("world"));
}

/// Returns the greeting for `name`.
fn greet(name: &str) -> String {
    format!("Hello, {name}!")
}

#[cfg(test)]
mod tests {
    use super::greet;

    #[test]
    fn greets_by_name() {
        assert_eq!(greet("world"), "Hello, world!");
    }
}

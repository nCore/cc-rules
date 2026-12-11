# Tests
- **Tests in files separate from the implementation**, one test file per impl file - not inline in the same file. (Rust: a `tests/` subfolder + `#[cfg(test)] #[path="tests/x.rs"] mod tests;`.)
- **Tests check behavior, not implementation.** A test for what the function should do for the user (scenario), plus explicit tests of security boundaries (an escape attempt + assert that it fails). Check errors by kind (enum/type), not by message text. Do not pin every branch and every word - tests must not be bigger than the code without a reason. No mutation tests in daily work. Framework/OS plumbing without its own logic - one integration test.
- A project can override this (e.g. project H: zero tests until the engine is shown working - decision 3 in its `_internal_docs/design/`).

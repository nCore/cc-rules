---
name: verify
description: How to prove that a change in this project works - verification commands and expected results. Use before handing over every step and for the baseline before editing.
---

# Verification: <project name>

Copy of the template `~/.claude/templates/verify-SKILL.md` → `<project>/.claude/skills/verify/SKILL.md`. Every command: exactly as it is run, and the expected result. A command that did not run is not "green".

## Always (every step)

| What       | Command                                                                    | Expected result                                    |
|------------|----------------------------------------------------------------------------|----------------------------------------------------|
| Formatting | `<e.g. cargo fmt --all -- --check>`                                        | exit 0, no diff                                    |
| Lint       | `<e.g. cargo clippy --workspace --all-targets -- -D warnings>`             | exit 0, zero new warnings compared to the baseline |
| Build      | `<e.g. cargo build --workspace>`                                           | exit 0                                             |
| Tests      | `<e.g. cargo test --workspace>` or "the project postpones tests: `<list>`" | all pass as in the baseline                        |
| Licenses   | `<e.g. cargo deny check>`                                                  | exit 0                                             |

## Run and effect

| What                  | Command                          | Expected result                 |
|-----------------------|----------------------------------|---------------------------------|
| <e.g. engine example> | `<e.g. cargo run --example <x>>` | `<concrete log line or output>` |

## What we do NOT accept as proof

- Only a typecheck / `cargo check` without running.
- "It should work" without command output.

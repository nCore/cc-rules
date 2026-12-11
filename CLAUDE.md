# Preferences

Rules are split by category in `~/.claude/rules/` (always loaded, no `paths` frontmatter):

- `personal-data.md` - CRITICAL: no personal data of the owner (e-mail, name, login) to external services, also not in `User-Agent`
- `facts.md` - facts about code only from files (file:line); external knowledge with a source; you look for sources first through `gh` and clone right away to `D:`; owner decisions only from their unambiguous statement
- `response-style.md` - Polish ASCII, short, simple language, no fancy dashes, notation
- `workflow.md` - small steps, each with an independent reviewer, then stop for owner review, do it once and do it right = quality not scope, no new repo for the same goal, game: progress = what you can play, main agent delegates, commit + push after a clean review, plan on a `feat/<plan>` branch (hook `~/.claude/hooks/pretooluse-shell.ps1`, logic in `hooks/lib/push-guard.ps1`, blocks push to main and force), when the step chain stops, you do not ask about what you can predict
- `code-change-scope.md` - codebase style (in structure our rules win), code language, only what was asked, orphans, one source of rules
- `licenses.md` - allowed dependency licenses (no MPL, no GPL), cargo deny; during research licenses do not block
- `delegation.md` - process sized to the step and always-rules (progress, criteria, prompt, reviewer, process cleanup, long runs, parallel agents); full step procedure in `~/.claude/procedures/agent-step.md`
- `debugging.md` - reproduction first, hypotheses with evidence, when not to hand over a fix
- `workflow-step.md` - step loop: spec → order → agent work → review + reviewer → commit + push → owner review → next step; owner fixes (commit `fix`)
- `code-design.md` - the simplest thing that is enough; general from use, not in advance; decide from references; SOLID
- `code-structure.md` - functions, classes where possible, files, mod.rs/lib.rs = table of contents, zero re-exports between crates, names that tell the whole truth, thin entry point, public API, examples instead of demo code
- `code-style.md` - paragraphs, early return, helpers, zero magic values, always `{}`, comments concrete (what it does, why)
- `code-performance.md` - optimization: measure before/after, gain within noise = revert, attempt log
- `tests.md` - behavior tests in separate files
- `git-and-commands.md` - conventional commits, commit done by the main agent, single commands, `find` forbidden, files only with Write/Edit
- `databases.md` - every interaction with a database: ask first
- `diagrams.md` - mermaid + validation with mmdc
- `work-log.md` - every project has a work log: what we did, which commands, why, what they give, what we found (no secrets)
- `cargo-environment.md` - cargo build-dir on `D:\CargoTargets`, cleaned every Sunday at 01:00 (first build after that starts from scratch)
- `spec-summary.md` - with a spec in the conversation: the most important findings, decisions to assess and anything else relevant (the owner does not always read the file)
- `voice-notifications.md` - after longer agent work / when the owner needs to act: male Polish voice (Windows `Microsoft Adam`), text with Polish characters

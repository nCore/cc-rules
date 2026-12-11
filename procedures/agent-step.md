# Agent step: full procedure

Details for `~/.claude/rules/delegation.md` (the rules that always apply are there). The main agent reads this file before ordering a step and before the review; the reviewer reads "Review after a step".

## Plan progress file
- Every plan has a progress file `progress.md` next to the spec (template: `~/.claude/templates/progress.md`). Only the main agent writes it (after each step, in the same commit as the step); step agents and the reviewer only read it.
- Content: plan branch, table of steps (step, status `todo` / `in progress` / `review` / `done` / `stop`; commit hashes are in `git log`), "what next" (1-3 sentences), open questions to the owner, owner notes after the fact to do.
- Goal: the step chain survives context compaction and a break. After resuming, the main agent starts from `progress.md` + `git log`, not from the memory of the conversation.

## Step acceptance criteria
- Every step in the spec has a checklist of criteria `- [ ]`, checkable (command + expected result or a concrete behavior).
- The step agent only ticks `- [x]` when it has checked. It does not change, remove or add criteria content. A criterion to change → stop of the chain (spec change, `workflow.md`).
- Step done = all criteria ticked and a clean review.

## Prompt of the agent implementing a step - always contains
1. **Scope: only this step** (step name from the spec/plan) + what the step does NOT do.
2. **What to read (orientation, always at the start):** `progress.md`, `git log -10`, the step acceptance criteria, the project's `CLAUDE.md`, the relevant sections of the spec and decisions (concrete numbers), the current code the step touches, the rules `~/.claude/rules/code-*.md`. Old code to port: exact files + what to cut.
3. **Split rule stated explicitly:** logic only in the library/engine; the application entry point does not change (or: only constants + one call); showing how it works as an example in the library; public API only for users.
4. **Project rules** (e.g. zero tests, no commit, do not touch docs outside the step spec / work log / test list, commands one at a time, build folder, database ban, `find` ban per `git-and-commands.md`).
5. **Baseline before editing:** before changing anything, the agent runs the verification (point 6) and writes down the existing errors and warnings. In the report it separates "was there before the step" from "introduced by me". A new warning = to fix, an old one = only listed.
6. **Verification:** commands from the project's `verify` skill (`.claude/skills/verify/SKILL.md`: command + expected result; the main agent creates it at the start of the plan from the template `~/.claude/templates/verify-SKILL.md`, `workflow-step.md` 0.4). Minimum: formatter + linter without new warnings, build, run and check a concrete effect (a log line, example output); manual error checks on a copy/temporarily, cleaned up after. Regression: criteria of previous plan steps that can be checked with a command are checked again.
7. **Report format (max N lines):** files with line counts, a log/output fragment, acceptance criteria (ticked / not and why), baseline vs new warnings, what was cut compared to the old code, decisions made on its own, **what it deliberately did not touch** (in the step scope or right next to it) and why, **every loosened gate** (section "Review after a step") with the reason.
8. When a step combines a fix and a new step - two PARTS reported separately.
9. Entries in the project work log per `work-log.md` for every environment change (installs, configuration, accounts).
10. If the project postpones tests (a list like `TODO_TESTS.md`), the agent adds the scenarios of its step to it - especially what it checked manually with a temporary code change.
11. Process cleanup and long runs per `delegation.md`, section "Always".

## Review after a step (main agent)
- **Application entry point** (`main`): is there anything besides constants and a library call.
- **Names vs behavior:** does every function do exactly what its name says; does the result of the work not get lost.
- **Dead and premature:** unused public types/functions, "just in case", a mechanism without a use case.
- **Consistency with decisions/spec:** the same value/name in code and documents; temporary "A now, B later".
- **Half-migration:** a rename or a move → everything updated: definitions, calls, `mod`, examples, docs, paths in strings. Every file in the diff belongs to the step; nothing by accident (lockfile, formatting of other files). A change of dependencies, toolchain/MSRV, lint policy only when the step plans it.
- **Units and coordinate systems** (code with physical numbers: angles, time, distances, coordinate spaces, linear/sRGB colors): you follow the unit from where the value is created to every use. Degrees/radians, ms/s, local/world will not come out of comparing similar code.
- **Style:** paragraphs, function and file length, named constants, `lib.rs`/`mod.rs` as a table of contents.
- **Loosened gates (the agent "makes green easier for itself"):** in the diff you look for: new `#[allow(...)]` / `eslint-disable` / `@ts-ignore`, `#[ignore]` / `.skip` / a removed or weakened test, a lowered threshold, a new exception in `deny.toml` / linter config, a swallowed error (`let _ =`, `.ok()`, empty `catch`, `unwrap_or_default` in place of an error). Tightening may be silent, loosening always loud: with a reason in the report and in the summary for the owner. No reason → revert. A verification command that did not run is not "green".

## Independent reviewer
- After each step, before the next one starts (`workflow.md`), the main agent launches a separate reviewer agent: agent type `reviewer` (`~/.claude/agents/reviewer.md`, the answer format and bans are there). In the prompt only: repo folder, diff range, spec path + step name, decisions file.
- It gets only: the diff, the spec/decisions sections with the step acceptance criteria, the `code-*.md` rules, the "Review after a step" list. It does NOT get the report of the implementing agent nor the main agent's conclusions (so that it is not anchored on their version).
- It only reads and changes nothing (zero edits, commits, installs). In its prompt the same bans as for every agent: database (`databases.md`), `find` (`git-and-commands.md`), personal data (`personal-data.md`).
- Adversarial task: find where the code does not meet the spec, the criteria or the review list.
- **Answer format:** first line = verdict: `CLEAN` (can go on), `FIXES` (there are `blocker` / `should-fix` to fix within the step scope), `STOP` (fixes within the step scope are not enough: misunderstood plan, a spec change or an owner decision is needed → stop of the chain, `workflow.md`). Then the notes, each: weight, `file:line`, what is wrong, proposal. Weights: `blocker` (bug, misunderstood spec, broken rule), `should-fix`, `nit`, `decision` (a tradeoff for the owner). What cannot be decided from the diff → "verify: <what to check>", not guessing. `CLEAN` may be given only after going through the whole review list and zero `blocker` / `should-fix`.
- The main agent merges the reviewer's notes with its own review. `nit` → decides itself. `decision` → into the owner report; if it blocks the next step → stop of the chain.
- **Rounds:** round = one review of a step (the first review is round 1). Fixes go to the same agent with the note "fix ONLY the reported notes, nothing new, round N of 3". A third review without `CLEAN` → stop of the chain and an escalation report: history of rounds (what was reported, what was fixed, why still not), cause, a proposal to split the step, a "Decision needed" section.

## Report for the owner (after a step)
- 1-3 places in the code (`file:line`) for the owner to read, with one sentence on what they will see there.
- Table of files (lines, what they do), log fragment, acceptance criteria, agent decisions to assess, what the agent deliberately did not touch, loosened gates, reviewer verdict and notes, own notes with the question "fix it?".

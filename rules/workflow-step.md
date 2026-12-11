# Step work loop

Order of work owner - main agent - agents. General rules in `workflow.md`, delegation rules in `delegation.md`, prompt content and review checklist in `~/.claude/procedures/agent-step.md`, facts in `facts.md`, decisions from references in `code-design.md` - here only the order.

## 0. Once per area: research and spec
1. How mature project references do it (e.g. Godot, Unreal, Unity) - in their code, with `file:line`.
2. Spec (size per `delegation.md`, "Process sized to the step"): shape of the solution, steps (goal, files, "Run", "Does NOT do", acceptance criteria `- [ ]`, line estimate), table of deferred items.
3. The owner accepts the spec; decisions go into the project decisions file. Spec, decisions and `progress.md` live in the project's internal documentation directory (by default `_internal_docs/`, like the work log; a project may have its own layout in its `CLAUDE.md`).
4. The main agent creates the branch `feat/<plan>`, `progress.md` next to the spec and (if missing) the project's `verify` skill (`delegation.md`).

## 1. Order (main agent)
- Prompt per `delegation.md`; agent in the background, meanwhile the main agent talks with the owner.

## 2. Work (agent)
- Orientation, baseline, code, verification, ticking off criteria (`delegation.md`); what cannot be checked by automation - temporary code, removed afterwards.
- Adds test scenarios (if the project defers them) and "Deviations (came up during work)" in the spec step.
- Report per `delegation.md`, questions.

## 3. Review (main agent + independent reviewer)
- "Review after a step" and "Independent reviewer" from `~/.claude/procedures/agent-step.md` + global rules (e.g. commit without attribution).
- `FIXES` → to the same agent, then review once more (rounds and escalation per `~/.claude/procedures/agent-step.md`).
- `CLEAN` → `progress.md` updated, commit + push (6), report for the owner (`~/.claude/procedures/agent-step.md`) and right away the next step (back to 1), without waiting for a sign (`workflow.md`). The owner reads and tests in parallel (4-5).

## 4. Owner test
- The main agent starts the program in the background; after it closes it shows whether data files changed.
- The owner checks manually and says what is wrong.

## 5. Fixes (loop 3-5)
- An owner remark goes first to `progress.md`, then to THE SAME agent (it has the context; when it is gone - a new agent with orientation per `delegation.md`): short, with a verification requirement and a report limit.
- A remark that is a new big topic ("for later") → entry in the spec's table of deferred items, not work now.
- Unclear remark → one question with options a/b, no guessing.
- Every fix goes through like a step: review (3), commit `fix` + push (6). Until the owner accepts the plan; then merge to `main` on their word (`workflow.md`).

## 6. Commit + push (after a clean review, without asking)
- Before the commit `git status`: a file outside the step scope (temporary, foreign, unknown) → you do not commit it, you report it to the owner.
- One commit per step, per `git-and-commands.md`; project hooks run (they fail → fix, never `--no-verify`). Right away `git push` to the plan branch `feat/<plan>` (`workflow.md`).

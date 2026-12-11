# My global Claude Code setup (`~/.claude`), in English

A translated copy of my global `~/.claude`: the same files and the same split, translated from Polish. Plugin list: `PLUGINS.md`.

The rules describe my own setup. Some parts are personal: answers in Polish ASCII, a Polish TTS voice, Windows paths, cargo on drive `D:`. Change them before you use the files. Every rule notes the date and the reason (an "owner decision" with a quote), so you can see why it exists.

## Layout

| Path                                     | What it is                                                                              |
|------------------------------------------|-----------------------------------------------------------------------------------------|
| `CLAUDE.md`                              | Table of contents of the rules, one line per file                                       |
| `rules/`                                 | Rules, always loaded (no `paths` frontmatter)                                           |
| `procedures/`                            | Longer procedures the rules point to (`agent-step.md` = full step procedure)            |
| `templates/`                             | `progress.md` (progress file of a plan), `verify-SKILL.md` (per project `verify` skill) |
| `agents/`                                | Subagents: `reviewer`, `legal`, `docs-consistency-checker`, `race-condition-analyzer`   |
| `hooks/`                                 | PowerShell hooks + tests (`pwsh -File hooks/tests/<x>.tests.ps1`)                       |
| `commands/`, `output-styles/`, `skills/` | Slash command, output style, skill                                                      |
| `settings.json`                          | My settings                                                                             |

## The workflow in short

1. **Research and spec, once per area.** How do mature references solve it (with `file:line`)? Then a spec: steps, what each step does NOT do, checkable acceptance criteria. I accept the spec. (`rules/workflow-step.md`)
2. **Plan on its own branch** `feat/<plan>` with a `progress.md` next to the spec. A hook blocks push to main and force push. (`rules/workflow.md`)
3. **The main agent does not code, it delegates.** One step = one agent = one report. The prompt has scope, what not to do, a baseline before edits, the project `verify` commands, bans. (`rules/delegation.md`, `procedures/agent-step.md`)
4. **Independent reviewer after every step.** It sees only the diff and the step spec, never the author's report. Verdict CLEAN / FIXES / STOP, max 3 rounds, then escalation. (`agents/reviewer.md`)
5. **CLEAN → commit + push, short report, next step right away.** The chain stops only at the end of the plan, on a decision I must make, on STOP, or on a broken build it cannot fix. (`rules/workflow.md`)
6. **I read and test when I want.** My remarks go back as `fix` steps through the same loop.

Cross-cutting rules: facts about code only with `file:line` (`rules/facts.md`), ask before any database access (`rules/databases.md`), never send personal data to external services (`rules/personal-data.md`), measure before and after any optimization (`rules/code-performance.md`), a work log in every project (`rules/work-log.md`).

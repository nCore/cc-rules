# Owner decisions behind `rules/workflow.md`

History and quotes. The rules themselves are in `~/.claude/rules/workflow.md`.

- 2026-10-30, do not ask about what can be predicted: "if you are able to predict that you do not need my input in the next steps, then do them right away".
- 2026-11-03, commit and push after a clean review: "commit after a clean review and push right away, we do not want to lose anything".
- 2026-11-03, every step with a reviewer: "if there will now be an independent agent that checks only the diff, does not know the context and will be able to catch nonsense, then b".
- 2026-11-03, plan on its own branch, merge on the owner's word: "a - definitely".
- 2026-11-07, "change everything":
  - stop after each step replaces "next step right away" from 2026-11-03; reason: code the owner did not understand ended with the project being abandoned,
  - "do it once and do it right" = quality, not scope; reason: reading it as "full scope right away" gave 11 engines without a game,
  - no new repo for the same goal,
  - game project: progress = what you can play (`game-project.md`).
- 2026-11-21 (project C, plan `ui`), stop after each step removed: "drop that stop rule - leave the rest", after "if we have some plan, then we push that plan and do it". After a clean review the next step right away; the list of chain stops (end of plan, decision, `STOP`, build failure, spec change) stays.

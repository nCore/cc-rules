# Work log (every project)

- Every project has a work log: `_internal_docs/work-log.md` (or the project's internal documentation folder, if different). Goal: be able to reproduce everything we did on the machine and in the project (e.g. setting up the environment on a new server).
- An entry after every action that changes the environment or the project beyond the code itself: installs, system and service configuration, accounts, databases, permissions, tools, deployments.
- Entry: date, goal (1 sentence), commands in order (exactly as run), for each one "why" and "what it gives" (effect, result), who ran it (agent / owner).
- **Findings also go into the work log:** everything we found (facts about the system/device/data, analysis results, hypothesis verdicts, decisions), briefly and with a source (`file:line`, address, command), not only commands. The work log must give the full picture of knowledge without reading the whole conversation (owner decision 2026-11-15, project B: "please write down everything we found, we need full info").
- **Project handoff kept up to date:** you update it at every stop of the step chain and at every change of topic, not only at the end of the day. A session can break off suddenly (limit, crash) and then an old handoff misleads (owner decision 2026-11-17, project B: "ah, to the global one?" to the proposal "we update the handoff at every stop of the chain and every change of topic").
- New entries at the bottom. Wrong steps stay in the work log with a note on what went wrong and how it was fixed.
- **No secrets** (passwords, keys, tokens) - instead of the value `<password from the password manager>` or "entered manually".
- Applies to the main agent and every subagent (explicitly in the agent's prompt).

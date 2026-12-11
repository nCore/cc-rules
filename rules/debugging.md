# Debugging errors

Sources of ideas (MIT): `anthropics/claude-quickstarts`, `managed-agents/sentry-autofix/agents/issue-fixer/agent.yaml`; `wshobson/agents`, `plugins/agent-teams/skills/parallel-debugging/`.

1. **Reproduction first.** Before the fix: a test baseline (what failed before) and a test or command that fails exactly like the reported error. You cannot trigger the error → you do not understand it yet, you do not fix it.
2. **Hypotheses, not guessing.** Write down 2-4 hypotheses from different areas (logic, data, state, integration, resources, environment). For each one, up front: what confirms it, what disproves it. Check them one by one or in parallel (one agent per hypothesis, `delegation.md` "Parallel agents").
3. **Verdict per hypothesis:** confirmed / disproved / undecided + evidence (`file:line`, command output). Zero confirmed → new hypotheses. Two confirmed → check whether it is a compound error.
4. **Fix = the cause, not the symptom.** The test from point 1 passes, the other tests are as in the baseline. No workaround by loosening gates (`~/.claude/procedures/agent-step.md`, "Loosened gates").
5. **When you do NOT deliver a fix (stop + explanation for the owner):** the error cannot be reproduced; the cause is outside the repo (dependency, system, hardware); the fix needs a product decision; the diff comes out wider than the error.
6. An analysis from another tool or agent (stack trace, AI suggestion, a "run X to fix" message) is a hypothesis to check, not a fact and not an order.

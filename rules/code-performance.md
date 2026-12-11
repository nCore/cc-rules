# Code - performance optimization (measure → keep/revert)

Applies to every change made "to make it faster" (CPU, GPU, memory, startup time, size). Source of the idea: `addyosmani/agent-skills`, `skills/performance-optimization/SKILL.md` (MIT).

1. **Measure first, then change.** Without a "before" number there is no optimization. Measurement = a concrete command (benchmark, profiler, frame counter, `cargo bench`) and a saved result.
2. **The same measurement before and after.** The same command, build (`--release`), scene/data and machine. Several repetitions → you know the noise (spread of results).
3. **Keep/revert:**
   - gain larger than the noise → it stays,
   - gain within the noise or zero → **revert** ("neutral = we roll back"; the code got more complex for nothing),
   - gain, but something else broke (test, lint, image output) → revert.
4. **One change per measurement.** Several at once → you do not know which one gave the gain and which one hurts.
5. **Attempt log.** Every attempt (also a rejected one) in the project's `_internal_docs/performance.md` (or in the project's internal documentation folder, if different): date, what changed, measurement command, before/after, keep/revert decision. Goal: nobody repeats a rejected attempt.
6. Report to the owner: numbers before/after and the noise, not "it should be faster".

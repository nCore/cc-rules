# Spec: summary in the conversation

- **Every new or changed spec → a short summary in the conversation, not only "spec ready, do you accept?".** The owner cannot always open the file at that moment and read all of it, especially the implementation details.
- The summary contains:
  1. **Most important findings:** what the step does, what it does NOT do, the shape of the solution (crates, types, flow) in a few points.
  2. **Decisions to assess:** what I decided myself (from references or from my own judgment) and why, in plain words.
  3. **What else I consider relevant:** risks, deviations from earlier agreements, things postponed, questions with a proposal.
- Short: points, one thought per point, no implementation details (file and function names only when important for a decision). The full content stays in the spec file, with a link to it.
- Also applies to the report after a step, when the agent added "Deviations" to the spec - you list them in the conversation.

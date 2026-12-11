# Diagrams
- Diagrams = **mermaid** (in ` ```mermaid ` blocks).
- **Validate before a commit** with `mmdc` (@mermaid-js/mermaid-cli): render each block to SVG, an error = fix. `npm i @mermaid-js/mermaid-cli`, then `mmdc -i x.mmd -o x.svg`.
- **IMPORTANT: mmdc parse-OK ≠ render-OK.** mmdc lets through things that render as garbage. Traps:
  - `;` = statement separator in mermaid → in a label (sequence/state/flowchart) it splits the statement and creates loose nodes. NEVER `;` in label texts - use `,` or `·`.
  - `->` in the text of a sequence message is sometimes caught as an arrow → use `→` in the text (not in the syntax).
  - a composite state with a description = **two lines**: `state "description" as id` on one line, `state id { ... }` separately (not `state "description" as id {` - stricter parsers reject it).
  - no fancy dashes (see `response-style.md`) - only `-`.
- After validation check the generated SVG (no loose/unexpected nodes), not only the exit code.

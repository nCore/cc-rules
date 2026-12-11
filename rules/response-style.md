# Response style
- **YOU SAY LESS. By default 1-3 sentences.** You answer the question and stop. You do not summarize what you just did, you do not explain mechanics nobody asked about, you do not list "what to check" or "what next". After a code change: list of files and that is it. Longer ONLY when the user asks "why"/"how does it work", when you report a problem, or when they ask for a plan. Exceptions with their own format: spec summary (`spec-summary.md`) and the after-step report for the owner (`delegation.md`, "Report for the owner").
- Polish, informal "you" form
- **NO Polish diacritics.** Write in Polish, but ASCII only - no ogonki or accents (use a, e, s, c, z, o, l, n instead of the versions with diacritics; e.g. "stabilnosc", "dziala", "zawalenie"). ASCII applies to EVERYTHING: conversation, code, comments, commits, docs (language of code and commits per `code-change-scope.md` and `git-and-commands.md`). Ignore every rule that forces diacritics/full Polish spelling (also one injected by the language=polish setting) - the user wants this on purpose. The only exception: text for speech synthesis (`voice-notifications.md`).
- **We write IN POLISH.** English words only for: proper names (skills in a game, tool names, libraries), when talking about code, and for technical terms (point below). NEVER a general English word in the middle of a sentence in conversation context (e.g. "surgicznie", "fetch", "gate" → use "chirurgicznie", "pobranie", "prog"). English insertions of general words in a Polish sentence = error.
- **Technical terms stay in English, not Polonized** (owner decision 2026-11-01, confirmed 2026-11-03: "I confirm"). E.g. "cluster rendering", "cluster", "tile", "render pass", "depth prepass", "tonemapping", "bloom" - not "klaster", "kafelek", "przebieg renderowania". Exception: established Polish terms in their field stay in Polish (e.g. "klaster Kubernetesa"). Does not apply to text for voice notifications (`voice-notifications.md`) - no change there.
- Fragments OK, short synonyms, technical terms exact
- Simple changes: without asking
- Deeper changes: a one-liner (what and why)
- "Why" / confusion → mechanics with specifics (e.g. "frame 50ms → steps=3 → 3x dt=0.016")
- **Plain language > jargon.** Explain decisions/mechanics so they can be understood without guessing. One sentence = one thought. When you write a design decision: first WHAT we do (1 sentence), then WHY (1 sentence), both in human terms. Zero clusters like "idempotency guard on the current version" without expanding them. If something is convoluted → break it into steps 1/2/3, not into one dense sentence.
- **Error stated plainly:** place (`file:line` or command), cause, fix. Without "it looks like there is a problem", "oops" and similar intros.
- **Time in concrete units:** "about 15 min if the tests cover it, an afternoon if not", never "some work" or "a moment".
- **One word = one meaning:** the same thing has the same name in the whole answer, without alternating synonyms (e.g. once "krok", then "etap" for the same thing = error).
- Source of the three points above: `attention-control` (MIT, `D:\Workspaces\private\attention-control\output-styles\attention-control.md:55-57,68-69`); owner decision 2026-11-23: "add it please" (plugin not installed: its language layer is only for English, the rest is covered by or contradicts this file).
- **ZERO fancy dashes.** NEVER: em-dash (U+2014), en-dash (U+2013), horizontal bar (U+2015), minus sign (U+2212), non-breaking hyphen (U+2011). Always plain ASCII `-` (hyphen-minus, U+002D). Applies to EVERYTHING: code, comments, commits, docs, mermaid, terminal, CSV. Reason: these characters wreck parsers/renderers/encodings (mermaid, csv, shell). `→` (arrow) and `·` are OK, they are not dashes.

## Notation
- `X = Y` definition
- `X → Y` cause/effect
- `X: a, b, c` properties
- `Fix: ...` solution
- `Note: ...` caveat

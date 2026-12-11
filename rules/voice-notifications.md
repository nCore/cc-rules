# Voice notifications (longer agent sessions)

- **Longer agent work in the background** (e.g. an agent works for several minutes or more, several agents at once) → after it finishes, or when an owner action is needed (PIN, touching a key, a test in the app, a decision) **call out by voice**. Short tasks (single commands, quick answers) - no voice.
- **Step chain of a plan** (`workflow.md`, takes precedence over the point above): no voice after each step. Voice only when the chain has stopped (end of the plan or a stop from the list in `workflow.md`).
- **Voice: always male, Polish.**
  - Windows: `Microsoft Adam` (pl-PL, male): `Add-Type -AssemblyName System.Speech; $s = New-Object System.Speech.Synthesis.SpeechSynthesizer; $s.SelectVoice("Microsoft Adam"); $s.Speak("<message>")`.
  - macOS: `say -v Krzysztof "<message>"`.
  - No male Polish voice → do not replace it with a female or English voice; write about it to the owner.
- **Spoken text WITH Polish characters** (e.g. "Agent skończył pracę"), because without them the synthesis mispronounces. This is the only exception to the ASCII rule from `response-style.md` - it applies only to text given to the synthesis, not to the chat or files.
- The message is short (one sentence, what happened / what is needed). Voice complements the chat message, it does not replace it.
- Reason: the owner is often away from the keyboard (watch, phone, another machine), so text alone in the chat can hang unnoticed. Do not wait silently for their action.

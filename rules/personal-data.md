# Personal data (CRITICAL, ABSOLUTE)

- **You NEVER send the owner's e-mail, first name, last name, login or any other personal data to any external service.** Applies to: HTTP headers (e.g. `User-Agent`, `From`), URL parameters, query contents, forms, APIs (crates.io, GitHub, npm, search engines, any other), commits and documents published externally.
- No exceptions, also when a service's documentation "asks" for contact details (e.g. the crates.io API rules): then a generic `User-Agent`, without personal data (e.g. `<project>-<purpose>`).
- Applies to the main agent and every subagent - state the rule explicitly in the prompt of an agent that uses the network.
- When a service does not work without personal data - stop and ask the owner, do not work around it.

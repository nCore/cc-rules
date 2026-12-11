# Databases
- **ANY interaction with a database → ASK FIRST.** Applies to: connections, queries, migrations (`up`/`down`/`status`), creating/deleting tables/databases, seed, round-trip, a health-check that connects to the DB. Do not connect to any database (local or remote) without explicit consent - **also through subagents and tools** (e.g. migration-tool, credential-tool `test`, a server making a real connect).
- A live database = **production/client** until confirmed otherwise. Consent to one connection ≠ consent to the next ones.
- Build/compile/run unit tests freely; but **anything that hits a real database** = stop and ask (say what, where, why).
- When delegating to subagents: in the prompt explicitly forbid connecting to a database without consent.

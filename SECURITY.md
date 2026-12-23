# Security Policy

This repository contains sanitized reference documentation and example templates only.

- Never commit live `config.yml`, `mcp.json`, `models.yml`, `.env`, `auth-broker.token`, `agent.db`, or `auth-broker-snapshot.enc`.
- Keep provider keys and OAuth tokens in the OMP credential store (`omp auth-broker`) or environment variables referenced by name.
- Restrict delegated agents (e.g., desktop MCP workers) strictly to directories and content you are comfortable sharing with that application; a task prompt does not shrink OS-level folder permissions.

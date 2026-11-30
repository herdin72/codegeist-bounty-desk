# Bounty Desk

First-pass triage for security reports in Jira — duplicates, scope, CVSS 3.1, completeness and a researcher reply — as a Jira issue panel, a Rovo agent and a Rovo MCP server. Codegeist 2026 entry (Apps for Software Teams; Best Agents, Best app with Atlassian MCP).

## Structure
- `manifest.yml` — rovo:agent, 6 actions, rovo:mcp, jira:issuePanel, jira:projectSettingsPage, issue-created trigger
- `src/core/` — pure triage engine (similarity, scope, CVSS 3.1, completeness, triage) — `npm test` (23 tests)
- `src/jira.js` — Jira REST v3 via @forge/api
- `src/index.js` — action handlers, trigger, UI resolver
- `src/frontend/index.jsx` — UI Kit issue panel + settings page
- `prompts/agent.txt` — Rovo agent prompt
- `demo/sample-reports.md` — sample data

## Deploy
```
export FORGE_EMAIL=... FORGE_API_TOKEN=...   # or forge login --read-token
npm install
forge register          # replaces app.id
forge deploy
forge site provision    # demo site with Jira + Rovo (90 days)
forge install --demo-site --product jira
# for judges
forge deploy -e production   # then Developer console → Distribution → Sharing → copy link
```

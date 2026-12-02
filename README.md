# Brandexa agent skills

Skills that teach coding agents (Claude Code, Cursor, Codex and others that read agent skills) how to work with Brandexa.

| Skill | What it does |
|---|---|
| [`brandexa-ai-visibility`](skills/brandexa-ai-visibility) | An evidence-based AI visibility workflow: measure, diagnose, fix, then measure again. With Brandexa connected over MCP it reads your tracked data. Without it, it works from public pages. |

## Install

```bash
npx skills add brandexa-hq/skills
```

In Claude Code you can also use the plugin marketplace:

```bash
/plugin marketplace add brandexa-hq/skills
/plugin install brandexa@brandexa
```

Or copy `skills/brandexa-ai-visibility` into your agent's skills folder. On claude.ai, zip that folder and upload it under Settings, Skills.

To let the skill read your tracked data, connect Brandexa over MCP: `https://www.brandexa.com/api/mcp`.

## Issues and contributions

Open an issue or a pull request in this repository. Changes to the workflow should cite a primary source in `references/evidence.md`.

## License

MIT. `brandexa-ai-visibility` is adapted from the Elmo `aeo` skill (MIT, Blue Whale Software, LLC). See [LICENSE.md](LICENSE.md).

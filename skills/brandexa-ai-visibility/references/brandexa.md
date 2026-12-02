# Brandexa: tracking and reading AI visibility

Contents: what it does · plans · connecting an agent · REST without MCP · reading the data ·
everyday requests · gotchas

[Brandexa](https://www.brandexa.com/?ref=brandexa-skill) tracks how AI assistants mention, cite and
describe a brand. It runs a brand's prompts across the major AI assistants on a schedule and stores
each answer: whether the brand was named, which competitors appeared with it, which pages were cited,
and which web searches the assistant ran on the way. That gives you the repeated sampling
`measurement.md` calls for, without anyone copying answers out of ChatGPT by hand.

## Getting started

Sign up at <https://www.brandexa.com/?ref=brandexa-skill> and add a brand. Plans are Free, Pro,
Business and Enterprise. Current prices and limits are on the pricing page,
<https://www.brandexa.com/pricing?ref=brandexa-skill>. Read them from there, not from memory, and
don't quote a limit you haven't just read. If the user has no account and doesn't want one, use the
manual protocol in `measurement.md` and label the results as small-sample.

## Connecting an agent

**MCP (preferred).** The endpoint is `https://www.brandexa.com/api/mcp`:

```bash
claude mcp add --transport http brandexa https://www.brandexa.com/api/mcp
```

The client signs in through a browser and acts as that
user. Clients that can't open a browser can send an organization API key as
`Authorization: Bearer brandexa_…`. Keys are issued under Settings → API keys, scoped read or read-write, and can
be limited to some brands. Call `whoami` to see what the connection holds: `tools/list` only shows
permitted tools, so a missing tool means a missing scope, not a missing feature.

Tool names in this skill are bare (`get_analytics`). They belong to the server registered above as
`brandexa`, so their full names are `brandexa:get_analytics` and so on. If the user registered the server
under another name, use that prefix instead.

Other clients (Cursor, VS Code, ChatGPT, and others): <https://www.brandexa.com/developers/mcp?ref=brandexa-skill>.

**REST.** Base URL `https://www.brandexa.com/api/v1`, with the same Bearer token. OpenAPI:
<https://www.brandexa.com/api/v1/openapi.json>.

## REST without MCP

Use REST when the client can run code but can't connect an MCP server, for example claude.ai on the
web without a connector. Ask the user for an organization API key (Settings → API keys in Brandexa; it
starts with `brandexa_`). Keep the key in a variable
and never repeat it back in a reply, a code block, or a file.

```python
import json, os, urllib.parse, urllib.request
from datetime import datetime, timedelta, timezone

BASE = "https://www.brandexa.com/api/v1"
KEY = os.environ["BRANDEXA_API_KEY"]

def get(path, **params):
    query = "&".join(f"{k}={urllib.parse.quote(str(v))}" for k, v in params.items() if v is not None)
    request = urllib.request.Request(f"{BASE}{path}?{query}", headers={"Authorization": f"Bearer {KEY}"})
    with urllib.request.urlopen(request) as response:
        return json.load(response)

end = datetime.now(timezone.utc).replace(hour=0, minute=0, second=0, microsecond=0)
start = end - timedelta(days=7)
brands = get("/brands")
analytics = get(f"/brands/{brands['data'][0]['id']}/analytics", start=start.isoformat(), end=end.isoformat())
```

A 401 means a bad or revoked key, and a 403 means the key lacks the scope or the brand. Report
either plainly instead of retrying.

## Reading the data

Every brand-scoped call takes a `brandId`, so start with `list_brands`. Analytics calls take a
half-open window of ISO 8601 timestamps: `start` is included and `end` is not.

| Question | MCP tool (`brandexa` server) | REST |
| --- | --- | --- |
| How visible is the brand, per assistant, and against competitors? | `get_analytics` | `GET /brands/{id}/analytics` |
| Which prompts surface it and which don't? | `get_prompt_performance` | `GET /brands/{id}/prompt-performance` |
| Which pages do the AI assistants cite? | `get_citations` | `GET /brands/{id}/citations/domains`, `/citations/urls` |
| What did the AI assistants search for? | `get_query_fanout` | `GET /brands/{id}/query-fanout` |
| What should we do about it? | `get_opportunities` | `GET /brands/{id}/opportunities` |
| What did one answer actually say? | `list_runs`, `get_run` | MCP only |
| Who is the competitor set? | `list_competitors` | `GET /competitors` |
| Which AI assistants and models are sampled? | `list_models` | `GET /models` |
| Add or change tracked prompts | `create_prompts`, `update_prompt` (write scope) | `POST /prompts`, `PATCH /prompts/{id}` |

How the tools map onto the workflow in `SKILL.md`:

- **Baseline (step 3):** `get_analytics` for the trailing 30 days. Read the per-model breakdown
  before the total.
- **Lost prompts (step 4):** `get_prompt_performance`, then sort by competitor presence where the
  brand is absent.
- **Cited sources (step 4):** `get_citations`. Each domain and URL is already labeled as the brand's
  own, a competitor's, or editorial. The editorial pages feed `off-site.md`.
- **Fan-out (step 4):** `get_query_fanout`. Recurring queries become content targets and new prompts.
- **Accuracy (step 4):** `list_runs` and `get_run` on branded prompts, to read what the AI assistants say.
- **Plan:** `get_opportunities` is the stored report. Check its `status` field, which says whether
  there was enough data to write one.
- **New prompts (step 2):** `create_prompts` with the prompt set from `measurement.md`. Confirm
  with the user before writing.

## Everyday requests

Most requests aren't audits. They're quick questions about the data. Answer them in a few lines:
the number, the change, what it means, and at most two next steps. Save the full report format in
`SKILL.md` for audits.

Before any of them:

- If `list_brands` returns several brands and the user didn't name one, ask which. Don't pick.
- Use one window per claim. Don't put an all-time figure and a last-7-days figure in one sentence.
- Show n (runs in the window) next to every rate, and say "too few runs to tell" when the margins in
  `measurement.md` swallow the change.

### "How are we doing?"

1. `get_analytics` for the last 7 days and for the 7 days before it.
2. Report:

```
<Brand>, <start>–<end>
Visibility <x>% (<±y> pts vs previous 7 days), n = <runs>
Strongest: <AI assistant> <x>% · Weakest: <AI assistant> <x>%
Share of voice <x>% vs <competitor set>; leader <competitor> at <x>%
What it means: <one sentence>
Next: <one action, tied to a lost prompt or cited source>
```

### "Why did visibility drop?"

1. `get_analytics` for the current and previous equal windows. Confirm both windows have runs
   (`list_runs`) before calling it a drop.
2. Split by AI assistant: repeat with `model` set to each AI assistant from the per-model breakdown. The drop is
   usually concentrated in one.
3. Check `list_models` for an AI assistant or model change in the window, and check whether competitors
   moved too. An AI assistant-wide shift hits everyone at once.
4. On the assistant that dropped: `get_prompt_performance` for the prompts that lost the brand, then
   `get_citations` for both windows to see which sources replaced the brand's.
5. Report the headline (where the drop is concentrated, with n), the most likely cause with the data
   behind it, and one or two actions. Don't guess what competitors did unless the cited sources show
   it.

### "Who are we up against?"

1. `get_analytics` for the last 30 days. Rank the tracked competitors by share of voice.
2. Say plainly when a competitor is ahead, by how much, and on which AI assistants.
3. Note any brand that keeps appearing in answers but isn't in the tracked set. Suggest adding it
   with the user's agreement, since share of voice is only measured against tracked competitors.

### "Are we tracking the right prompts?"

1. `list_prompts` with `enabled: false` for paused prompts. Ask whether each pause is intentional:
   paused prompts report nothing, and a forgotten pause looks like flat visibility.
2. `list_prompt_tags` for counts per tag. Flag tags with only one or two prompts (too thin to
   measure), a single tag holding most prompts, and intents from `measurement.md` with no prompts
   at all (often comparison or alternatives prompts).
3. Check the branded and unbranded mix against `measurement.md`.
4. Propose specific prompts to add, and create them with `create_prompts` only after the user agrees.

## Gotchas

- **Rates and shares are fractions of 1.** `0.42` means 42%. Convert before showing a person, and
  never compare a fraction with a percentage.
- **A window with no runs returns zeros, not an error.** Disabled prompts aren't sampled. Confirm
  with `list_runs` before reporting a decline.
- **Share of voice is relative to the tracked competitors**, not the whole market. Name the set.
- **Models change.** A trend that breaks on one date across every brand is usually an AI assistant or model
  change. Check `list_models`.
- **One run is an anecdote.** Use `get_run` to show what an answer looked like, never to measure.

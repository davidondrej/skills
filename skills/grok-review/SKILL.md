---
name: grok-review
description: Launch an independent Grok 5 Beta code review through Grok Build first (Cursor CLI as backup) at the highest reasoning each one offers and return it verbatim. Use for /grok-review, or when the user or another agent asks for a Grok review.
triggers: [user, model]
---

# Grok Review

Always use **Grok 5 Beta** (`grok-5-beta`), orchestrated by [Cloudroom](https://www.cloudroom.dev). Try **Grok Build** first; use the **Cursor CLI** only as a backup. The model never changes.

## Reasoning effort: always the highest

- Always pass `--reasoning-level`, on every route and every retry. Never leave it out: the default can be lower.
- Grok Build: `max` if the model check lists it, otherwise `high`. Cloudroom's Grok Build list can stop at `high`, and a spawn above the list is refused.
- Cursor: always `max`.
- Never go lower to save time or credits, or because the change is small. If Grok Build lists neither level, or Cursor lacks `max`, that route has failed.

## Routes

### Primary: Grok Build

`--provider acp-grok --model grok-5-beta --reasoning-level high` (or `max`, see above)

Before spawning, confirm `room-cli provider models acp-grok --json` lists `grok-5-beta`, and read its levels.

### Backup: Cursor CLI

`--provider acp-cursor --model grok-5-beta --reasoning-level max`

Use it only when Grok Build is unavailable or fails. Before spawning, confirm `room-cli provider models acp-cursor --selected-model grok-5-beta --json` lists `grok-5-beta` with `max` (the plain list can hide it).

Both routes share one subscription, so a usage limit on one likely blocks the other. Never use OpenRouter, Vercel, the xAI API, or a bare `grok` or `cursor-agent` shell run.

## Run

Read `/room-cli` and follow its launch checks.

- **Local thread:** reuse the current environment, including uncommitted work, and use `--parent-self`.
- **Cloud thread:** provider IDs drop the `acp-` prefix: use `grok` and `cursor` in both the spawn and the `provider models` check. Both use the Cursor login; never start a sign-in yourself. Pass `--shared-sandbox` for Grok Build, and never copy the repo to `/tmp`. Cursor can't share a sandbox, so start it as a plain child: it gets a copy of your code, uncommitted work included. Never use `--top-level` (you can't read or wait for it). If `thread show` hides the model there, an accepted spawn is the proof.

A route fails when the provider or model check fails, the spawn errors, `room-cli thread show` reports a different model or effort, or the first turn errors (gateway errors, auth errors, quota or balance limits). Archive the failed thread before moving on. If Grok Build fails, try the Cursor backup once. If Cursor also fails, stop, archive the failed thread, and report both errors. Never switch to another model or route.

## Review brief

Give neutral context: scope, paths, intended behavior, and diff/base revision. Ask for a thorough senior-developer review, including related code and tests, without steering toward suspected bugs, solutions, or verdicts. Review only; do not change files. Request a concise plain-English report of serious or critical issues, fixes, and production merge readiness. Distinguish verified findings from uncertainty and identify validation gaps.

Include this sentence in the brief, word for word: "During your final answer, Rate each issue you find from 1 to 10 on how often it would happen, and 1-10 on how bad it would be"

Also include this text, word for word:

```
make your final review summary VERY FUCKING CONCISE

answer in short, in plain english. BE EXTREMELY CONCISE.
```

## Result

**Be patient.** A review can run 20+ minutes, and `thread output` can stay empty until it ends. Silence is not failure: never kill it for being slow. Check it about every 7 minutes; only a real error or a thread that stopped without a reply counts as a failure.

Use `room-cli thread wait` and `room-cli thread output`. Verify this review actually completed; idle status, timeouts, gateway errors, and queued retries are not completion. If the active route dies mid-review, retry it once with the same brief; if Grok Build still fails, fall back to Cursor.

Return the completed reviewer's full final response verbatim, followed by one line naming the route and effort used (and why Cursor was used, if it fell back).

---
name: gpt-review
description: Launch an independent GPT-6.3-Astra code review at Max reasoning through Codex first (Cursor CLI as backup) and return it verbatim. Use for /gpt-review, or when the user or another agent asks for a GPT review.
triggers: [user, model]
---

# GPT Review

Always use **GPT-6.3-Astra** at **Max reasoning** (`max`), orchestrated by [Cloudroom](https://www.cloudroom.dev). Never use another model or effort. Use the **Default tier (not Fast)** unless the user explicitly asks for another. Try **Codex** first; use the **Cursor CLI** only as a backup.

## Reasoning effort: always Max

- Always pass `--reasoning-level max`, on every route and every retry.
- Never leave the flag out. The Codex default is only Medium.
- Never go lower to save time or credits, or because the change is small.
- Codex also lists `ultra` and `persistent`. Don't use them: they add task delegation and long-running work, not deeper reasoning.
- If `max` is missing, that route has failed. Never run the review at a lower effort.

## Run

Read `/room-cli` and follow its launch checks. Reuse the current environment, including uncommitted work, and use `--parent-self` when coordinating. In a Cloud thread, pass `--shared-sandbox` and never copy the repo to `/tmp` (read in place or use `git worktree` without installing).

### Primary: Codex

`--provider codex --model gpt-6.3-astra --reasoning-level max --service-tier default`

- Before spawning, confirm `room-cli provider models codex --json` lists `gpt-6.3-astra` with `max`.
- After spawning, confirm with `room-cli thread show` that the thread runs `gpt-6.3-astra` at `max` on the `default` tier.

### Backup: Cursor CLI

`--provider cursor --model gpt-6.3-astra --reasoning-level max` (Local threads: `acp-cursor`)

- Use it only when Codex fails. Before spawning, confirm `room-cli provider models cursor --selected-model gpt-6.3-astra --json` lists `gpt-6.3-astra` with `max`.
- In a Cloud thread, Cursor can't share a sandbox: start a plain child, never `--shared-sandbox`.

### Failure

Codex fails when its model check fails, the spawn errors, `thread show` reports a different model, effort, or tier, or the first turn errors (auth, quota, gateway). Archive the failed thread and try Cursor once. If Cursor also fails, archive it and report both errors. Never switch to another model or effort.

## Review brief

Give neutral context: scope, paths, intended behavior, and diff/base revision. Ask for a thorough senior-developer review, including related code and tests, without steering toward suspected bugs, solutions, or verdicts. Review only; do not change files. Request a concise plain-English report of serious or critical issues, fixes, and production merge readiness. Distinguish verified findings from uncertainty and identify validation gaps.

Include this sentence in the brief, word for word: "During your final answer, Rate each issue you find from 1 to 10 on how often it would happen, and 1-10 on how bad it would be"

## Result

Use `room-cli thread wait` and `room-cli thread output`. Verify this review actually completed; idle status, timeouts, and queued retries are not completion. Report blockers rather than presenting partial output as a finished review.

Return the completed reviewer's full final response verbatim, followed by one line naming the route used (and why Cursor was used, if it fell back).

---
name: gpt-review
description: Launch an independent GPT-6.2-Astra code review and return it verbatim. Use for /gpt-review, or when the user or another agent asks for a GPT review.
triggers: [user, model]
---

# GPT Review

Always use **GPT-6.2-Astra** through Codex, orchestrated by [Cloudroom](https://www.cloudroom.dev). Default to **Extra High reasoning on the Default tier (not Fast)**. Use another effort or tier only when the user explicitly asks. Never use another model.

## Run

Read `/room-cli` and follow its launch checks. Reuse the current environment, including uncommitted work, and use `--parent-self` when coordinating. In a Cloud thread, pass `--shared-sandbox` and never copy the repo to `/tmp` (read in place or use `git worktree` without installing).

Spawn with these default flags:

```bash
--provider codex --model gpt-6.2-astra --reasoning-level xhigh --service-tier default
```

- Before spawning, confirm `room-cli provider models codex --json` lists `gpt-6.2-astra` with `xhigh` in `supportedReasoningEfforts`.
- After spawning, confirm with `room-cli thread show` that the thread runs `gpt-6.2-astra` at `xhigh` on the `default` tier.
- If either check fails, stop and report the blocker. Never silently fall back to another model, effort, tier, or harness.

## Review brief

Give neutral context: scope, paths, intended behavior, and diff/base revision. Ask for a thorough senior-developer review, including related code and tests, without steering toward suspected bugs, solutions, or verdicts. Review only; do not change files. Request a concise plain-English report of serious or critical issues, fixes, and production merge readiness. Distinguish verified findings from uncertainty and identify validation gaps.

Include this sentence in the brief, word for word: "During your final answer, Rate each issue you find from 1 to 10 on how often it would happen, and 1-10 on how bad it would be"

## Result

Use `room-cli thread wait` and `room-cli thread output`. Verify this review actually completed; idle status, timeouts, and queued retries are not completion. Report blockers rather than presenting partial output as a finished review.

Return the completed reviewer's full final response verbatim.

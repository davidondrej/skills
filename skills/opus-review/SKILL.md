---
name: opus-review
description: Launch an independent Opus 5.6 code review at Max reasoning through Claude Code and return it verbatim. Use for /opus-review, or when the user or another agent asks for an Opus review.
triggers: [user, model]
---

# Opus Review

Always use **Opus 5.6** (`claude-opus-5-6`) at **Max reasoning** (`max`) through Claude Code, orchestrated by Cloudroom. Never use another model or effort.

## Reasoning effort: always Max

- Always pass `--reasoning-level max`, on every route and every retry.
- Never leave the flag out. The Claude Code default is only High.
- Never go lower to save time or credits, or because the change is small.
- Claude Code also lists `ultracode`. Don't use it: it is Extra High plus multi-agent work, which is below Max.
- If `max` is missing, stop and report it. Never run the review at a lower effort.

## Run

`--provider claude-code --model claude-opus-5-6 --reasoning-level max`

- Before spawning, confirm `room-cli provider models claude-code --json` lists `claude-opus-5-6` with `max`.
- After spawning, confirm with `room-cli thread show` that the thread runs `claude-opus-5-6` at `max`.

Read `/room-cli` and follow its launch checks. Reuse the current environment, including uncommitted work, and use `--parent-self` when coordinating. In a Cloud thread, pass `--shared-sandbox` (except for the Cursor fallback) and never copy the repo to `/tmp` (read in place or use `git worktree` without installing).

If the user names another harness, read its skill and use it with the same model, effort, workspace, brief, and output requirements.

## Subscription fallback

Only on a confirmed Claude subscription limit: stop its reviewer to prevent duplicate retries, tell the user, and launch a fresh Cursor CLI reviewer with the same brief: `--provider cursor --model claude-opus-5-6 --reasoning-level max` (Local threads: `acp-cursor`). Use Cloudroom's Cursor provider; for direct execution, read `/cursor-cli` and verify model options with `cursor-agent --list-models`.

Report other failures or unavailable model/effort as blockers. Never silently downgrade, switch accounts, enable paid overages, or buy credits.

## Review brief

Give neutral context: scope, paths, intended behavior, and diff/base revision. Ask for a thorough senior-developer review, including related code and tests, without steering toward suspected bugs, solutions, or verdicts. Review only; do not change files. Request a concise plain-English report of serious or critical issues, fixes, and production merge readiness. Distinguish verified findings from uncertainty and identify validation gaps.

Include this sentence in the brief, word for word: "During your final answer, Rate each issue you find from 1 to 10 on how often it would happen, and 1-10 on how bad it would be"

## Result

Use `room-cli thread wait` and `room-cli thread output` (or the selected harness's equivalents). Verify this review actually completed; idle status, timeouts, and queued retries are not completion. Report blockers rather than presenting partial output as a finished review.

Return the completed reviewer's full final response verbatim.

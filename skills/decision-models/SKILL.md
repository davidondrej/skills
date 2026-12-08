---
name: decision-models
description: Choose and compare System One decision models, gateways, and rerankers. Use when designing or changing classification, routing, scoring, ranking, security-review, or abuse-screening features, or deciding whether to use TypeSafe Jev or another decision model. For TypeSafe Jev's request syntax only, use the jev skill.
---

# Decision models

Never default to TypeSafe Jev.

Jev invented the System One decision-model category and still leads request volume. It is no longer frontier on accuracy, calibration, or value. Dozens of drop-in competitors share the same `state + questions` (`noul`, `choice`, `score`) contract with free output tokens.

## Check live catalogs first

This market moves fast. Before picking a model, verify live availability, pricing, and Zero Data Retention (ZDR):

- OpenRouter live models + Artificial Analysis Decision Index: `GET https://openrouter.ai/api/v1/models?output_modalities=decisions`
- OpenRouter live ZDR endpoints: `GET https://openrouter.ai/api/v1/endpoints/zdr`
- Vercel AI Gateway live models (`type: "evaluation"`): `GET https://ai-gateway.vercel.sh/v1/models`
- Independent leaderboards: Artificial Analysis Decision Index, DecideBench (`gptbased.com/best-for/decisions`), DecisionBench, AIM System One Index.

## Strong lesser-known winners

- **Liquid AI (`liquid/d1.3-ultra`, `d1.2-ultra`, `d1.2`):** Best default drop-in. Same price as Jev (`$0.042/M`; `d1.2` is `$0.02/M`). Leads Artificial Analysis Decision Index and classification with low flip rate and ~190 ms OpenRouter latency. ZDR on OpenRouter and live on Vercel AI Gateway. Catch: 65K context limit.
- **Perplexity (`perplexity/pplx-decider-v1.3`, `v1.2`):** Best value and long context. Half Jev's price (`$0.02/M` paid; free rate-limited tier on OpenRouter). Open weights, 262K context, strong accuracy and calibration, ZDR on OpenRouter, live on Vercel AI Gateway.
- **Nace.AI (`nace-ai/drex-max`, `drex-max-v1.2`):** Top pure accuracy for async jobs. 262K context, strong calibration, ZDR on OpenRouter via DeepInfra (`$0.06/M`; `drex-max-v1.2` is `$0.04/M` on Vercel AI Gateway). Catch: slower (~400–650 ms).
- **Microsoft (`microsoft/decision-1.1`):** Fast enterprise option (~156 ms live, `$0.042/M`, 0.2% flip, Azure ZDR, live on Vercel AI Gateway). Catch: 32K context limit.
- **Dedicated rerankers (`voyage-rerank-2.5-lite`, `cohere/rerank-4-fast`):** Beat decision models for search ranking. Score up to 1,000 items in one pass with zero position bias.

## Famous options and their catches

- **TypeSafe Jev (`jev-1.13`, `jev-1.14`):** Fastest raw OpenRouter latency (~75–85 ms), `$0.042/M`, 262K opt-in context, ZDR. Catch: mid-pack accuracy now, higher flip rate (~2.3–2.9%), first-option position bias, coarse 2-decimal probabilities, and underconfident `noul` scores. Keep only when raw latency beats accuracy.
- **Google Gemini Decision 1 (`google/gemini-decision-1`):** Strong accuracy, 0% flip rate, 262K context, multimodal (audio, video, PDF). Catch: 2.4x Jev's cost (`$0.10/M`), no OpenRouter ZDR endpoint, and occasional safety refusals on benign inputs. Avoid for security or sensitive abuse screening.
- **Cloudflare Clef (`cloudflare/clef`, `clef-flash`, `clef-omni`):** Open weights (Apache 2.0) and ZDR. Catch: bottom-quartile accuracy, slow, expensive (`$0.192–$0.24/M` for `clef`), and not on Vercel AI Gateway. Skip.
- **OpenAI GPT-6 Luna Decisions (`openai/gpt-6-luna-decisions`):** 1.05M context, prompt caching, 0% flip, ZDR. Catch: `$0.10/M` with weaker accuracy and poor calibration. Use only when you need 1M-token context.
- **Small LLMs (Flash-Lite, nano, Haiku):** 2–6x pricier, 2–4x slower, and flip often on retries. Use only when you need generated text or explanations.

## How to choose

- **General default (<=65K tokens):** `liquid/d1.3-ultra`.
- **High-volume loops or long text (65K–262K):** `perplexity/pplx-decider-v1.3` (or `v1.2`).
- **Async high-stakes checks (security, abuse, moderation):** `liquid/d1.3-ultra`, `nace-ai/drex-max`, or `perplexity/pplx-decider-v1.2` with ZDR enforced.
- **While-typing UI (<200 ms budget):** Benchmark `liquid/d1.3-ultra` and `microsoft/decision-1.1` against `jev-1.14` on live latency.
- **Search ranking over many candidates:** Use a cross-encoder reranker instead of multi-round `choice` prompts.
- **Audio, video, or PDF state:** `google/gemini-decision-1` (only if OpenRouter ZDR is not required).

## Gateways and hosting

- **Vercel AI Gateway:** Hosts Liquid, Perplexity, Nace.AI (`drex-max-v1.2`), Microsoft, Google, OpenAI, Baseten, and TypeSafe under one gateway. Use the generic `POST /v1/decisions` route (or AI SDK `experimental_decide`), not the TypeSafe-only `/typesafe/v1/systemone` path. Supports built-in conditional **Decision Fallbacks** to escalate low-confidence answers automatically. Does not host Cloudflare Clef.
- **OpenRouter:** Unified `POST /api/alpha/decisions` route for 45+ decision models. Pass `provider: { allow_fallbacks: false, zdr: true, data_collection: 'deny' }` for private user content. Always verify the chosen model has a live ZDR endpoint first.

## Nuances before shipping

- **Recalibrate every threshold on switch.** Probability scales differ by model and by primitive (`noul` vs `choice`). Never copy Jev cutoffs (`0.70`, `0.85`, `0.90`, score bars) without measuring 30–100 real labeled cases.
- **Pin dated model snapshots** on security, moderation, and calibrated-threshold routes so silent upstream updates cannot shift cutoffs.
- **Watch context limits and truncation.** Check whether your state fits 32K (Microsoft), 65K (Liquid), or needs 262K (Perplexity, Drex, Jev, Gemini).
- **Guard against position bias.** If a `choice` has many options, shuffle or rotate finalists, or switch to a reranker.
- **Keep rules in code.** Decision models still fail at counting, math, dates, and untrusted prompt injections inside `state`.

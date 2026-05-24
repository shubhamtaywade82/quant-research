# Strategy builder run summary

- **Generated (UTC):** 2026-05-24T08:40:00Z
- **Query:** Find breakout strategies for BTC

## Where outputs live

| Artifact | Path |
|----------|------|
| Machine-readable catalog | `/home/nemesis/project/trading-workspace/coindcx/strategy_builder/lib/strategy_builder/output/strategies/catalog.json` |
| This summary | `/home/nemesis/project/trading-workspace/coindcx/strategy_builder/lib/strategy_builder/output/reports/PIPELINE_RUN.md` |
| Per-strategy Markdown cards | `/home/nemesis/project/trading-workspace/coindcx/strategy_builder/lib/strategy_builder/output/reports/*.md` (only **pass**) |
| Per-strategy JSON cards | `/home/nemesis/project/trading-workspace/coindcx/strategy_builder/lib/strategy_builder/output/strategies/*.json` (only **pass**) |

## Catalog (1 strategies)

| # | ID | Name | Family | Status | Score | Trades | Expectancy |
|---|----|------|--------|--------|-------|--------|------------|
| 1 | `session_range_mean_reversion_20260524083945` | Session Range Mean Reversion | session_mean_reversion | **reject** | 0.000 | — | — |

## Notes

- Rich Markdown + JSON strategy cards are produced in the **document** phase **only** for strategies with status **pass**.
- **watchlist** / **reject** entries appear here and in `catalog.json` with full nested backtest and ranking data for deeper inspection.

# Strategy Builder Research

We want this system to generate strategies based on the data observation of the assets multiple timeframes generating an edge strategy which accuratly gives Buy/Sell at limit, and along with possible TPs and SL(IF NEEDED) ETC THIS SYYEM SHOULF THINK LIKE A TRADER FIND PATERNS IDENTIFY WHAT SHOULF IF UNDERSTAND FROM THE ASSETS DATA AND THEN BUILD STRATEGIES LIKE A RESEARCH ANALYSE OF INSTITIONSAL DESK PROP TRADRS

WHAT SHOULD BE THE AGENT FLOW AND HOW CAN WE MAKE IT THINK LIKE A TRADER USING LLM

## Direct decision

Build the system as a **trader-research pipeline**, not as a chatty analyst.

The LLM should do three things only:

1. **Interpret market state**
2. **Generate trade hypotheses**
3. **Critique and document strategies**

The system should do everything else deterministically:

* feature extraction
* pattern labeling
* signal generation
* backtesting
* ranking
* risk validation
* paper/live execution

That is how you make it behave like a trader instead of a generic LLM.

---

## Critical risks / invariants

### 1) The LLM must not “predict price”

It must not output:

* “BTC will go up”
* “buy now”
* “sell now”

It must output:

* market regime
* setup hypothesis
* entry trigger
* invalidation
* stop logic
* targets
* confidence
* why the setup has edge

### 2) Final trade decisions must be deterministic

The LLM proposes.
The engine verifies.

### 3) The system must think in **market state**, not in indicators

Indicators are inputs, not the strategy itself.

A trader thinks in:

* trend / range / compression / expansion
* liquidity sweep
* failed breakout
* reclaim
* continuation
* reversal
* session context
* volatility regime
* orderflow pressure

---

# Agent flow

## 1) Market observation layer

This is the input brainstem.

It should ingest for each instrument:

* OHLCV across multiple timeframes
* session tags
* volatility regime
* structure state
* liquidity map
* volume profile
* relative strength vs broader market
* orderbook/trade impulse if available

From this, build a **market state object**.

Example:

```json
{
  "symbol": "BTC-USDT-PERP",
  "regime": "trend_up_compression",
  "session": "london_overlap",
  "higher_tf_bias": "bullish",
  "mid_tf_structure": "higher_high_higher_low",
  "lower_tf_state": "pullback_into_support",
  "volatility": "contracting",
  "volume": "expanding_on_retrace",
  "liquidity": ["equal_highs_above", "buy_side_liquidity_pool"],
  "bias": "long_only"
}
```

This is what the LLM should reason over.

---

## 2) Pattern mining layer

This is where the system finds repeated shapes.

The LLM should compare current market state against a library of known patterns:

* session breakout
* range compression breakout
* trend pullback continuation
* failed breakout reversal
* liquidity sweep and reclaim
* mean reversion to VWAP / value area
* impulse continuation after displacement
* multi-timeframe alignment setups

It should answer:

* What pattern is forming?
* What confirms it?
* What invalidates it?
* What is the cleanest entry location?
* Is this continuation or reversal?
* Is this a high-quality trade or just noise?

---

## 3) Strategy synthesis layer

This layer converts observation into a candidate strategy.

Each strategy candidate should include:

* name
* pattern family
* market regime it belongs to
* required timeframes
* entry condition
* limit entry location
* stop loss logic
* take profit logic
* partial exits
* trailing rule
* time-based invalidation
* no-trade filters
* expected edge rationale

Example output shape:

```json
{
  "name": "London Compression Breakout Retest",
  "direction": "long",
  "entry_type": "limit",
  "entry_zone": "retest of breakout level after 5m close above range high",
  "stop_loss": "below retest low",
  "take_profits": [
    { "rr": 1.0, "size": 0.4 },
    { "rr": 2.0, "size": 0.3 },
    { "rr": 3.0, "size": 0.3 }
  ],
  "trail": "move to breakeven after 1R, trail below 5m swing low after 2R",
  "invalidation": [
    "no volume expansion",
    "fails to hold breakout level",
    "session ends"
  ],
  "edge_reason": "Compression into session expansion with higher TF bullish bias"
}
```

---

## 4) Deterministic validation layer

Every proposed strategy must be tested against history.

This layer decides:

* does it actually work?
* on which symbols?
* on which sessions?
* on which regimes?
* with which parameters?
* is it stable out of sample?

This layer must compute:

* expectancy
* win rate
* average R
* profit factor
* max drawdown
* consistency
* session-wise performance
* regime-wise performance
* instrument-wise performance
* parameter robustness

If it fails robustness, reject it.

---

## 5) Strategy ranking layer

Rank only after validation.

Rank on:

* edge quality
* stability
* drawdown control
* execution cleanliness
* cross-instrument consistency
* regime consistency

Do not rank on raw PnL alone.

---

## 6) Documentation / playbook layer

Every passing strategy becomes a trader playbook card.

That card should tell a human trader:

* what to look for
* when to trade
* when not to trade
* what entry looks like
* where to place SL
* how to scale out
* when to trail
* what invalidates the setup

This is how the system becomes a research desk, not a signal spammer.

---

# How to make it “think like a trader”

## 1) Give the LLM the same mental model a trader uses

The prompt should force it to reason in this sequence:

### Market context

* Is the market trending or ranging?
* Is volatility expanding or contracting?
* Which session are we in?
* Where is the liquidity?
* What is the higher timeframe bias?

### Setup identification

* What pattern is forming?
* Is it continuation or reversal?
* What is the trigger candle or trigger condition?
* Is the entry a limit entry or confirmation entry?

### Trade construction

* Where is the invalidation?
* Where is the stop?
* Where are the first, second, third exits?
* Should I scale out?
* Should I trail aggressively or loosely?

### Risk assessment

* Is the setup clean enough?
* Is the reward-to-risk acceptable?
* Is the move already extended?
* Is the setup late?

That is trader cognition.

---

## 2) Use “desk roles” instead of one monolithic agent

Do not use one agent for everything.

Use specialized roles:

### Observer

Builds market state from data.

### Pattern Analyst

Finds candidate setups.

### Trade Designer

Converts setup into executable strategy.

### Risk Manager

Rejects weak setups and computes position sizing, SL, TP, and invalidation.

### Skeptic / Red Team

Tries to kill the setup.

### Validator

Runs backtests and robustness checks.

### Archivist

Stores only proven strategy cards.

This mimics an institutional desk.

---

## 3) Force structured outputs

Never let the model freewrite.

Make it emit only schema-validated JSON with fields like:

* market_state
* pattern
* setup_quality
* trade_plan
* risk_plan
* confidence
* reasons
* rejection_reason_if_any

That keeps it disciplined.

---

## 4) Add a “setup quality score”

A trader does not treat every pattern equally.

The LLM should score each setup on:

* higher timeframe alignment
* session quality
* liquidity clarity
* volatility state
* entry precision
* stop placement quality
* target availability
* extension risk

Only high-score setups proceed to backtest.

---

## 5) Make it adversarial

A good desk does not accept the first idea.

Every candidate strategy should be challenged by the skeptic agent:

* Is this already overextended?
* Is this actually random chop?
* Is the stop too wide?
* Is the target unrealistic?
* Does this only work in one session?
* Is the edge just hindsight fitting?

This prevents hallucinated strategies.

---

# Recommended end-to-end flow

## Stage A: Data → state

1. Fetch MTF OHLCV
2. Build feature vectors
3. Classify regime
4. Tag session
5. Detect structure/liquidity

## Stage B: State → hypothesis

1. LLM inspects market state
2. LLM proposes pattern hypothesis
3. LLM generates strategy candidates

## Stage C: Hypothesis → validation

1. Deterministic signal engine converts candidate to signals
2. Backtest over history
3. Walk-forward validation
4. Cross-instrument validation
5. Regime validation

## Stage D: Validation → promotion

1. Rank strategy
2. Document strategy card
3. Promote only robust setups to paper trading
4. Monitor live performance drift

---

# What the agent should output

For each asset and timeframe stack, the agent should output:

* market regime
* dominant pattern
* best setup candidate
* entry type: limit or confirmation
* entry zone
* stop loss
* targets
* trailing logic
* invalidation rules
* expected edge justification
* confidence
* validation status

That is the right output format for a trader-research system.

---

# What not to do

Do not build:

* a generic “chat assistant”
* a signal generator that guesses direction
* a strategy writer without validation
* an indicator name matcher
* a single-agent autotrader

Those systems look intelligent and fail badly.

---

# Best implementation principle

## LLM = reasoning over structure

## Engine = execution over rules

That is the correct split.

The LLM should behave like:

> “I see a compression regime, higher timeframe bullish bias, liquidity above the range, and a clean retest. This supports a long breakout-retest setup with defined invalidation.”

Not like:

> “Buy now.”

---

# Final recommendation

Build the agent as a **multi-stage trader-research operating system**:

1. Observe
2. Classify
3. Hypothesize
4. Design
5. Validate
6. Rank
7. Document
8. Paper trade
9. Monitor
10. Promote or kill

That is how you make it think like a trader.

If you want, I can turn this into a **concrete agent graph / module architecture** with exact Ruby classes, prompts, tool contracts, and JSON schemas.

Give a concrete agent graph / module architecture with exact Ruby classes, prompts, tool contracts, and JSON schemas.

## Agent graph

```text
Instruments → SnapshotBuilder → FeatureBuilder → RegimeClassifier
            → PatternMiner → StrategySynthesizer
            → SkepticReview → CandidateValidator
            → SignalGeneratorFactory → Backtester
            → WalkForwardRunner → Ranker
            → StrategyCardWriter → PromotionGate
```

### Role split

| Role            | Responsibility                   | Deterministic? |
| --------------- | -------------------------------- | -------------- |
| Observer        | Build market state from data     | Yes            |
| Pattern Analyst | Find candidate setups            | LLM-assisted   |
| Trade Designer  | Convert setup into trade plan    | LLM-assisted   |
| Risk Manager    | Impose stop/TP/size constraints  | Yes            |
| Skeptic         | Kill weak setups                 | LLM-assisted   |
| Validator       | Schema + backtest + walk-forward | Yes            |
| Archivist       | Persist strategy cards           | Yes            |

---

## Exact Ruby module architecture

Use a single top-level namespace:

```ruby
module TradingResearch
end
```

### 1) Orchestration

```ruby
# app/services/trading_research/agent/orchestrator.rb
module TradingResearch
  module Agent
    class Orchestrator
      def initialize(tool_registry:, llm_client:, logger: Rails.logger)
        @tool_registry = tool_registry
        @llm_client = llm_client
        @logger = logger
      end

      def call(instrument:, timeframes:, mode: :research)
        # 1. load data
        # 2. build features
        # 3. classify regime
        # 4. mine patterns
        # 5. synthesize strategy candidates
        # 6. validate
        # 7. rank
        # 8. export cards
      end
    end
  end
end
```

### 2) Market data

```ruby
# app/services/trading_research/data/snapshot_builder.rb
# app/services/trading_research/data/candle_loader.rb
# app/services/trading_research/data/instrument_resolver.rb
```

### 3) Feature and state

```ruby
# app/services/trading_research/features/feature_builder.rb
# app/services/trading_research/features/session_analyzer.rb
# app/services/trading_research/features/structure_analyzer.rb
# app/services/trading_research/features/volatility_analyzer.rb
# app/services/trading_research/features/volume_analyzer.rb
# app/services/trading_research/features/mtf_analyzer.rb
# app/services/trading_research/state/regime_classifier.rb
# app/services/trading_research/state/liquidity_map_builder.rb
```

### 4) Pattern mining and strategy synthesis

```ruby
# app/services/trading_research/patterns/pattern_miner.rb
# app/services/trading_research/patterns/pattern_library.rb

# app/services/trading_research/strategy/strategy_synthesizer.rb
# app/services/trading_research/strategy/strategy_template_catalog.rb
# app/services/trading_research/strategy/strategy_prompt_builder.rb
# app/services/trading_research/strategy/candidate_validator.rb
# app/services/trading_research/strategy/strategy_card_builder.rb
```

### 5) Signals and backtest

```ruby
# app/services/trading_research/backtest/signal_generator_factory.rb
# app/services/trading_research/backtest/signal_generator/condition_registry.rb
# app/services/trading_research/backtest/signal_generator/entry_evaluator.rb
# app/services/trading_research/backtest/signal_generator/generator.rb

# app/services/trading_research/backtest/engine.rb
# app/services/trading_research/backtest/fill_model.rb
# app/services/trading_research/backtest/slippage_model.rb
# app/services/trading_research/backtest/partial_exit_model.rb
# app/services/trading_research/backtest/trailing_model.rb
# app/services/trading_research/backtest/walk_forward_runner.rb
# app/services/trading_research/backtest/metrics.rb
```

### 6) Ranking and documentation

```ruby
# app/services/trading_research/ranking/scorer.rb
# app/services/trading_research/ranking/gatekeeper.rb
# app/services/trading_research/ranking/robustness_checker.rb

# app/services/trading_research/documentation/strategy_card_writer.rb
# app/services/trading_research/documentation/markdown_exporter.rb
# app/services/trading_research/documentation/json_exporter.rb
```

### 7) Agent tools

```ruby
# app/services/trading_research/agent/tool_registry.rb
# app/services/trading_research/agent/tools/*.rb
# app/services/trading_research/agent/prompts/*.rb
```

---

## Concrete agent flow

### Stage A — Observe

Inputs:

* instrument
* timeframes
* historical candles
* session window
* optional orderbook / trade feed

Output:

* `MarketSnapshot`

### Stage B — Interpret

The LLM receives a compact market state and returns:

* regime
* pattern hypothesis
* setup quality
* risk context

### Stage C — Synthesize

LLM produces one or more structured `StrategyCandidate` objects.

### Stage D — Skeptic pass

A second LLM pass attacks the candidate:

* overextended?
* late entry?
* poor stop structure?
* weak edge?
* session mismatch?
* too much noise?

### Stage E — Validate

Deterministic checks:

* schema validation
* condition validity
* signal generation
* backtest
* walk-forward
* cross-instrument check
* regime check

### Stage F — Promote

Only surviving candidates become:

* ranked strategies
* strategy cards
* paper-trade candidates

---

## Tool contracts

Use one registry with strict input/output hashes.

### `fetch_candles`

```ruby
{
  name: "fetch_candles",
  description: "Fetch normalized OHLCV candles for an instrument and timeframe",
  input_schema: { ... },
  output_schema: { ... }
}
```

Input:

```json
{
  "instrument": "BTC_USDT_PERP",
  "timeframe": "5m",
  "start_time": "2026-04-01T00:00:00Z",
  "end_time": "2026-04-18T00:00:00Z"
}
```

Output:

```json
{
  "instrument": "BTC_USDT_PERP",
  "timeframe": "5m",
  "candles": [
    { "ts": "...", "open": 1, "high": 2, "low": 1, "close": 2, "volume": 100 }
  ]
}
```

---

### `build_market_snapshot`

```json
{
  "instrument": "BTC_USDT_PERP",
  "timeframes": ["1m", "5m", "15m", "1h"]
}
```

Output:

```json
{
  "instrument": "BTC_USDT_PERP",
  "timeframes": ["1m", "5m", "15m", "1h"],
  "snapshot": {
    "session": "london_overlap",
    "regime": "trend_up_compression",
    "bias": "long",
    "liquidity": {},
    "features": {}
  }
}
```

---

### `mine_patterns`

```json
{
  "market_snapshot_id": "snap_123",
  "pattern_library": ["compression_breakout", "pullback_continuation"]
}
```

Output:

```json
{
  "patterns": [
    {
      "name": "compression_breakout",
      "score": 0.84,
      "evidence": ["low_atr", "range_tightening", "higher_tf_bullish"]
    }
  ]
}
```

---

### `synthesize_strategies`

```json
{
  "market_snapshot_id": "snap_123",
  "patterns": ["compression_breakout"],
  "max_candidates": 5
}
```

Output:

```json
{
  "candidates": [
    {
      "strategy_id": "strat_001",
      "name": "London Compression Breakout Retest",
      "entry": { ... },
      "risk": { ... },
      "exits": { ... }
    }
  ]
}
```

---

### `validate_strategy_candidate`

```json
{
  "strategy_candidate": { ... },
  "instrument_universe": ["BTC_USDT_PERP", "ETH_USDT_PERP"]
}
```

Output:

```json
{
  "valid": true,
  "errors": [],
  "warnings": [],
  "normalized_strategy": { ... }
}
```

---

### `build_signals`

This is the critical bridge.

```json
{
  "strategy": { ... },
  "feature_series": [
    { "ts": "...", "features": { ... }, "close": 100 }
  ]
}
```

Output:

```json
{
  "signals": [
    {
      "ts": "...",
      "direction": "long",
      "entry_type": "limit",
      "entry_price": 100.5,
      "stop_loss": 99.2,
      "take_profit_levels": [
        { "price": 102.0, "size_pct": 40 },
        { "price": 103.5, "size_pct": 30 }
      ]
    }
  ]
}
```

---

### `backtest_strategy`

```json
{
  "strategy": { ... },
  "signals": [ ... ],
  "slippage_model": "orderbook_aware",
  "fee_model": "coindcx_futures_default"
}
```

Output:

```json
{
  "metrics": {
    "expectancy": 0.32,
    "profit_factor": 1.58,
    "max_drawdown": 0.11,
    "win_rate": 0.47,
    "trade_count": 93
  },
  "equity_curve": [ ... ],
  "trades": [ ... ]
}
```

---

### `rank_strategies`

```json
{
  "strategy_results": [
    { "strategy_id": "strat_001", "metrics": { ... } }
  ]
}
```

Output:

```json
{
  "ranked": [
    {
      "strategy_id": "strat_001",
      "score": 82.4,
      "decision": "pass"
    }
  ]
}
```

---

### `export_strategy_card`

```json
{
  "strategy": { ... },
  "metrics": { ... },
  "rank": 1
}
```

Output:

```json
{
  "markdown_path": "tmp/strategy_cards/strat_001.md",
  "json_path": "tmp/strategy_cards/strat_001.json"
}
```

---

## Prompt contracts

All prompts must be **schema-locked** and **role-specific**.

---

### 1) Observer prompt

```text
You are the market observer.

Given the supplied multi-timeframe OHLCV features, output only JSON.
Classify:
- regime
- session
- higher-timeframe bias
- structure
- volatility
- liquidity context

Do not propose trades.
Do not mention indicators by name unless they are already present in the input.
```

---

### 2) Pattern analyst prompt

```text
You are a pattern analyst on a crypto futures desk.

Your task is to detect recurring tradeable structures in the provided market state.
Only return JSON with:
- candidate_patterns
- evidence
- confidence
- rejected_patterns

Do not write strategy logic yet.
Do not predict price.
```

---

### 3) Trade designer prompt

```text
You are a trader designing an executable setup.

Use the market state and detected patterns to produce strategy candidates.
Each candidate must include:
- direction
- entry type
- entry zone
- invalidation
- stop loss
- targets
- partial exits
- trailing rule
- no-trade filters
- edge rationale

Only output JSON.
```

---

### 4) Skeptic prompt

```text
You are the skeptical desk reviewer.

Try to kill each candidate strategy.
Look for:
- late entries
- poor risk reward
- regime mismatch
- weak liquidity context
- false session assumptions
- overfitting
- unrealistic exits

Return only JSON with:
- accepted
- rejected
- reasons
- required_changes
```

---

### 5) Validator prompt

```text
You are the validation controller.

Your role is not to invent ideas.
Your role is to enforce schema correctness and reject invalid strategies.
Return only JSON with:
- valid
- errors
- warnings
- normalized_strategy
```

---

## JSON schemas

Use Draft 2020-12.

### `market_state.schema.json`

```json
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "type": "object",
  "required": ["instrument", "timeframes", "regime", "session", "bias", "features"],
  "properties": {
    "instrument": { "type": "string" },
    "timeframes": {
      "type": "array",
      "items": { "type": "string" },
      "minItems": 1
    },
    "regime": {
      "type": "string",
      "enum": ["trend_up", "trend_down", "range", "compression", "expansion", "chop"]
    },
    "session": {
      "type": "string",
      "enum": ["asia", "london", "ny", "asia_london_overlap", "london_ny_overlap", "closed"]
    },
    "bias": {
      "type": "string",
      "enum": ["long", "short", "neutral"]
    },
    "features": { "type": "object" },
    "liquidity": { "type": "object" }
  }
}
```

---

### `strategy_candidate.schema.json`

```json
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "type": "object",
  "required": ["strategy_id", "name", "direction", "entry", "risk", "exits"],
  "properties": {
    "strategy_id": { "type": "string" },
    "name": { "type": "string" },
    "family": { "type": "string" },
    "direction": { "type": "string", "enum": ["long", "short"] },
    "timeframes": {
      "type": "array",
      "items": { "type": "string" }
    },
    "session_filters": {
      "type": "array",
      "items": { "type": "string" }
    },
    "entry": {
      "type": "object",
      "required": ["type", "conditions"],
      "properties": {
        "type": { "type": "string", "enum": ["limit", "market", "stop"] },
        "conditions": {
          "type": "array",
          "items": { "type": "string" },
          "minItems": 1
        },
        "zone": { "type": "string" }
      }
    },
    "risk": {
      "type": "object",
      "required": ["stop_loss"],
      "properties": {
        "stop_loss": { "type": "string" },
        "position_sizing": { "type": "string" },
        "max_risk_pct": { "type": "number" }
      }
    },
    "exits": {
      "type": "object",
      "required": ["take_profits"],
      "properties": {
        "take_profits": {
          "type": "array",
          "items": {
            "type": "object",
            "required": ["rr", "size_pct"],
            "properties": {
              "rr": { "type": "number" },
              "size_pct": { "type": "number" }
            }
          }
        },
        "trail": { "type": "string" },
        "time_exit": { "type": "string" }
      }
    },
    "invalidation": {
      "type": "array",
      "items": { "type": "string" }
    },
    "edge_rationale": { "type": "string" }
  }
}
```

---

### `signal.schema.json`

```json
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "type": "object",
  "required": ["ts", "direction", "entry_type", "entry_price", "stop_loss", "take_profit_levels"],
  "properties": {
    "ts": { "type": "string" },
    "direction": { "type": "string", "enum": ["long", "short"] },
    "entry_type": { "type": "string", "enum": ["limit", "market", "stop"] },
    "entry_price": { "type": "number" },
    "stop_loss": { "type": "number" },
    "take_profit_levels": {
      "type": "array",
      "items": {
        "type": "object",
        "required": ["price", "size_pct"],
        "properties": {
          "price": { "type": "number" },
          "size_pct": { "type": "number" }
        }
      }
    }
  }
}
```

---

### `backtest_result.schema.json`

```json
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "type": "object",
  "required": ["metrics", "trades"],
  "properties": {
    "metrics": {
      "type": "object",
      "required": ["expectancy", "profit_factor", "max_drawdown", "win_rate", "trade_count"],
      "properties": {
        "expectancy": { "type": "number" },
        "profit_factor": { "type": "number" },
        "max_drawdown": { "type": "number" },
        "win_rate": { "type": "number" },
        "trade_count": { "type": "integer" }
      }
    },
    "trades": {
      "type": "array",
      "items": { "type": "object" }
    }
  }
}
```

---

## SignalGeneratorFactory design

This must be condition-driven, not family-driven.

```ruby
module TradingResearch
  module Backtest
    class SignalGeneratorFactory
      def self.build(strategy)
        conditions = strategy.dig("entry", "conditions") || []
        registry   = ConditionRegistry.build

        evaluator = EntryEvaluator.new(
          conditions: conditions,
          registry: registry
        )

        SignalGenerator::Generator.new(
          entry_evaluator: evaluator,
          direction: strategy["direction"].to_sym,
          entry_type: strategy.dig("entry", "type").to_sym,
          risk: strategy["risk"],
          exits: strategy["exits"]
        )
      end
    end
  end
end
```

### Condition registry rule

Every condition must be atomic:

* `mtf_bullish`
* `range_compression`
* `breakout_high`
* `retest_hold`
* `volume_spike`
* `liquidity_sweep_down`
* `reclaim_support`

Do not encode entire families in one condition.

---

## Recommended internal loop

Use this exact order:

1. `fetch_candles`
2. `build_market_snapshot`
3. `observe_market_state`
4. `mine_patterns`
5. `synthesize_strategies`
6. `skeptic_review`
7. `validate_strategy_candidate`
8. `build_signals`
9. `backtest_strategy`
10. `walk_forward`
11. `rank_strategies`
12. `export_strategy_card`

---

## Production invariant

The LLM is never allowed to:

* place trades directly
* bypass validation
* invent unsupported conditions
* skip backtesting
* skip regime checks

The deterministic engine owns truth.

The LLM owns hypothesis generation.

---

## Minimal class map for your repo

```text
app/services/trading_research/
  agent/
    orchestrator.rb
    tool_registry.rb
    prompts/
      observer_prompt.rb
      pattern_analyst_prompt.rb
      trade_designer_prompt.rb
      skeptic_prompt.rb
      validator_prompt.rb

  data/
    candle_loader.rb
    snapshot_builder.rb

  features/
    feature_builder.rb
    session_analyzer.rb
    structure_analyzer.rb
    volatility_analyzer.rb
    mtf_analyzer.rb
    volume_analyzer.rb

  state/
    regime_classifier.rb
    liquidity_map_builder.rb

  patterns/
    pattern_miner.rb
    pattern_library.rb

  strategy/
    strategy_synthesizer.rb
    candidate_validator.rb
    strategy_template_catalog.rb

  backtest/
    signal_generator_factory.rb
    signal_generator/
      condition_registry.rb
      entry_evaluator.rb
      generator.rb
    engine.rb
    walk_forward_runner.rb
    metrics.rb

  ranking/
    scorer.rb
    gatekeeper.rb
    robustness_checker.rb

  documentation/
    strategy_card_writer.rb
    markdown_exporter.rb
    json_exporter.rb
```

That is the concrete architecture.

If you want the next layer, I can turn this into a **full Rails file-by-file implementation plan with method bodies and RSpec file list**.

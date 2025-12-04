# System Architecture

## Component Flow

```
EventBridge Scheduler (Daily 9 AM UTC)
    ↓
Lambda: Market Data Collector
    ↓ (fetch & cache)
S3: Market Data Cache
    ↓
Lambda: Agent Orchestrator
    ↓ (invoke with context)
Bedrock Agent (Claude Sonnet)
    ├─ Action Group: Market Analysis
    ├─ Action Group: Portfolio Management
    └─ Action Group: Trade Execution
    ↓
Lambda: Trade Executor (simulated)
    ↓
DynamoDB: Trades & Portfolio
    ↓
CloudWatch Dashboard: Metrics & Performance
```

## Data Sources (Free/Low-Cost APIs)

- **USA Markets**: Alpha Vantage (free tier: 25 calls/day)
- **Europe Markets**: Yahoo Finance API (free)
- **Japan Markets**: Yahoo Finance API (free)

## Bedrock Agent Configuration

**Agent Role**: Investment Trader
**Starting Capital**: €1,000
**Model**: Claude 3.5 Sonnet (cost-effective, high reasoning)
**Knowledge Base**: Historical trade data from S3
**Action Groups**:
1. `analyze_markets` - Analyze current market conditions
2. `get_portfolio` - Retrieve current portfolio state
3. `execute_trade` - Simulate buy/sell operations
4. `calculate_metrics` - Compute performance metrics

## Cost Optimization Strategies

1. **Event-Driven**: No continuous polling, scheduled daily execution
2. **Data Caching**: S3 caching reduces API calls
3. **On-Demand DynamoDB**: Pay only for actual reads/writes
4. **Lambda Optimization**: Minimal memory allocation, fast execution
5. **Bedrock Prompt Caching**: Reuse system prompts to reduce tokens

# Autonomous Trading Agent - AWS Bedrock

An event-driven, serverless trading simulation agent that monitors USA, Europe, and Japan markets, makes autonomous trading decisions using AWS Bedrock, and tracks performance metrics.

## Architecture Overview

**Cost-Optimized Serverless Design:**
- EventBridge Scheduler triggers daily market analysis (no continuous operation)
- Lambda functions for agent orchestration and data processing
- Bedrock Agent for autonomous decision-making
- DynamoDB for trade history and portfolio state
- S3 for market data caching
- CloudWatch for metrics dashboard

## Key Features

- Multi-region market monitoring (USA, Europe, Japan)
- Autonomous buy/sell decisions via Bedrock Agent
- Simulated trade execution and tracking
- Starting capital: €1,000
- Performance metrics dashboard
- Pay-per-use pricing model

## Setup

1. Deploy infrastructure: `cd infrastructure && terraform init && terraform apply`
2. Configure market data sources in `config/data-sources.json`
3. Set trading parameters in `config/trading-params.json`

## Cost Estimate

- EventBridge: ~$1/month (daily triggers)
- Lambda: ~$2-5/month (minimal invocations)
- Bedrock: ~$5-10/month (Claude Sonnet for decisions)
- DynamoDB: ~$1-2/month (on-demand pricing)
- S3: <$1/month (data caching)
- **Total: ~$10-20/month**

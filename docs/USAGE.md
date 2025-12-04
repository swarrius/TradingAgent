# Usage Guide

## Daily Operation

The system runs automatically via EventBridge Scheduler at 9 AM UTC daily. No manual intervention required.

### Workflow

1. **Market Data Collection** (9:00 AM UTC)
   - Fetches latest prices for USA, Europe, Japan markets
   - Caches data to S3

2. **Agent Analysis** (9:01 AM UTC)
   - Bedrock Agent analyzes market conditions
   - Reviews current portfolio
   - Makes trading decisions

3. **Trade Execution** (9:02 AM UTC)
   - Executes approved trades
   - Updates portfolio in DynamoDB
   - Records trade history

4. **Metrics Calculation** (9:03 AM UTC)
   - Calculates performance metrics
   - Updates dashboard

## Manual Operations

### Trigger Trading Cycle Manually

```bash
aws lambda invoke \
  --function-name trading-agent-orchestrator-dev \
  --payload '{}' \
  response.json
```

### View Portfolio

```bash
aws dynamodb scan \
  --table-name trading-agent-portfolio-dev \
  --output table
```

### View Trade History

```bash
aws dynamodb scan \
  --table-name trading-agent-trades-dev \
  --output table
```

### Query Recent Trades

```bash
aws dynamodb query \
  --table-name trading-agent-trades-dev \
  --index-name timestamp-index \
  --key-condition-expression "timestamp > :ts" \
  --expression-attribute-values '{":ts":{"N":"'$(date -d '7 days ago' +%s)'"}}' \
  --scan-index-forward false \
  --limit 10
```

### View Market Data Cache

```bash
# List cached data
aws s3 ls s3://trading-agent-trading-data-dev/market-data/

# Download today's data
aws s3 cp s3://trading-agent-trading-data-dev/market-data/$(date +%Y-%m-%d).json .
cat $(date +%Y-%m-%d).json | jq .
```

### Check Agent Logs

```bash
# Orchestrator logs
aws logs tail /aws/lambda/trading-agent-orchestrator-dev --follow

# Market collector logs
aws logs tail /aws/lambda/trading-agent-market-collector-dev --follow

# Action handler logs
aws logs tail /aws/lambda/trading-agent-action-handler-dev --follow
```

### View Agent Decisions

```bash
aws logs filter-log-events \
  --log-group-name /aws/lambda/trading-agent-orchestrator-dev \
  --filter-pattern "Agent response" \
  --max-items 5
```

## Dashboard Access

### CloudWatch Dashboard

```bash
# Get dashboard URL
echo "https://console.aws.amazon.com/cloudwatch/home?region=us-east-1#dashboards:name=trading-agent-dashboard-dev"
```

### Custom Metrics Query

```python
# Python script to fetch and display metrics
import boto3
import json

dynamodb = boto3.resource('dynamodb')
portfolio_table = dynamodb.Table('trading-agent-portfolio-dev')
trades_table = dynamodb.Table('trading-agent-trades-dev')

# Get portfolio
portfolio = portfolio_table.scan()
print("Current Portfolio:")
print(json.dumps(portfolio['Items'], indent=2, default=str))

# Get recent trades
trades = trades_table.scan()
print("\nRecent Trades:")
print(json.dumps(trades['Items'][:10], indent=2, default=str))
```

## Adjusting Trading Parameters

### Update Risk Parameters

Edit `config/trading-params.json` and redeploy:

```bash
# Update parameters
vim config/trading-params.json

# No redeployment needed - agent reads from config
# But you can update agent instructions:
cd infrastructure
terraform apply
```

### Change Trading Schedule

Edit `infrastructure/main.tf`:

```hcl
schedule_expression = "cron(0 14 * * ? *)"  # 2 PM UTC
```

Then apply:

```bash
cd infrastructure
terraform apply
```

### Modify Agent Instructions

Edit the agent instruction in `infrastructure/bedrock.tf` and apply:

```bash
cd infrastructure
terraform apply
```

## Performance Analysis

### Calculate Returns

```python
import boto3
from decimal import Decimal

dynamodb = boto3.resource('dynamodb')
portfolio_table = dynamodb.Table('trading-agent-portfolio-dev')

INITIAL_CAPITAL = 1000  # €1,000

# Get current portfolio value
response = portfolio_table.scan()
holdings = response['Items']

cash = next((float(h['quantity']) for h in holdings if h['asset_id'] == 'CASH'), 0)
positions_value = sum(
    float(h.get('quantity', 0)) * float(h.get('current_price', 0))
    for h in holdings if h['asset_id'] != 'CASH'
)

total_value = cash + positions_value
total_return = ((total_value - INITIAL_CAPITAL) / INITIAL_CAPITAL) * 100

print(f"Initial Capital: €{INITIAL_CAPITAL:,.2f}")
print(f"Current Value: €{total_value:,.2f}")
print(f"Total Return: {total_return:.2f}%")
```

## Maintenance

### Clean Old Data

```bash
# Delete market data older than 90 days (handled by S3 lifecycle)
# Manual cleanup if needed:
aws s3 rm s3://trading-agent-trading-data-dev/market-data/ \
  --recursive \
  --exclude "*" \
  --include "$(date -d '90 days ago' +%Y-%m)*"
```

### Reset Portfolio

```bash
# WARNING: This deletes all trades and resets portfolio
aws dynamodb delete-table --table-name trading-agent-portfolio-dev
aws dynamodb delete-table --table-name trading-agent-trades-dev

# Recreate tables
cd infrastructure
terraform apply
```

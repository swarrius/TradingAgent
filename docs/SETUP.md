# Setup Guide

## Prerequisites

1. **AWS Account** with Bedrock access enabled
2. **AWS CLI** configured with appropriate credentials
3. **Terraform** >= 1.0
4. **Python** 3.12+
5. **pip** for Python package management

## Step-by-Step Setup

### 1. Enable AWS Bedrock

```bash
# Request model access in AWS Console
# Navigate to: AWS Bedrock > Model access
# Request access to: Claude 3.5 Sonnet
```

### 2. Configure AWS Credentials

```bash
aws configure
# Enter your AWS Access Key ID
# Enter your AWS Secret Access Key
# Default region: us-east-1
# Default output format: json
```

### 3. Clone and Configure

```bash
# Navigate to project directory
cd trading-agent

# Review and update configuration
vim config/trading-params.json
```

### 4. Deploy Infrastructure

```bash
# Make scripts executable
chmod +x scripts/*.sh

# Run deployment
./scripts/deploy.sh
```

### 5. Configure API Keys (Optional)

For Alpha Vantage API (optional, Yahoo Finance is primary):

```bash
# Get free API key from: https://www.alphavantage.co/support/#api-key

# Update Lambda environment variable
aws lambda update-function-configuration \
  --function-name trading-agent-market-collector-dev \
  --environment "Variables={BUCKET_NAME=your-bucket,ALPHA_VANTAGE_KEY=your-key}"
```

### 6. Prepare Bedrock Agent

After Terraform deployment, the Bedrock Agent needs to be prepared:

```bash
# Get agent ID from Terraform output
AGENT_ID=$(cd infrastructure && terraform output -raw bedrock_agent_id)

# Prepare the agent (this creates a version)
aws bedrock-agent prepare-agent --agent-id $AGENT_ID
```

This process takes 2-5 minutes. The agent must be in "PREPARED" state before use.

### 7. Test the System

```bash
# Manually trigger the orchestrator
aws lambda invoke \
  --function-name trading-agent-orchestrator-dev \
  --payload '{}' \
  response.json

# View response
cat response.json
```

### 8. Monitor Dashboard

```bash
# Open CloudWatch Dashboard
aws cloudwatch get-dashboard \
  --dashboard-name trading-agent-dashboard-dev
```

Or navigate to AWS Console > CloudWatch > Dashboards

## Verification Checklist

- [ ] Bedrock model access granted
- [ ] Terraform deployment successful
- [ ] Lambda functions created
- [ ] DynamoDB tables created
- [ ] S3 bucket created
- [ ] Bedrock Agent prepared
- [ ] EventBridge schedule active
- [ ] CloudWatch dashboard visible
- [ ] Test invocation successful

## Troubleshooting

### Bedrock Agent Not Working

```bash
# Check agent status
aws bedrock-agent get-agent --agent-id $AGENT_ID

# If status is not PREPARED, run:
aws bedrock-agent prepare-agent --agent-id $AGENT_ID
```

### Lambda Timeout Issues

Increase timeout in `infrastructure/lambda.tf`:
```hcl
timeout = 300  # Increase to 5 minutes
```

### Market Data Collection Fails

Check Lambda logs:
```bash
aws logs tail /aws/lambda/trading-agent-market-collector-dev --follow
```

## Cost Monitoring

Set up billing alerts:

```bash
aws cloudwatch put-metric-alarm \
  --alarm-name trading-agent-cost-alert \
  --alarm-description "Alert when estimated charges exceed $50" \
  --metric-name EstimatedCharges \
  --namespace AWS/Billing \
  --statistic Maximum \
  --period 86400 \
  --evaluation-periods 1 \
  --threshold 50 \
  --comparison-operator GreaterThanThreshold
```

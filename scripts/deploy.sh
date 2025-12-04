#!/bin/bash

# Deploy the trading agent infrastructure

set -e

echo "=== Trading Agent Deployment ==="
echo ""

# Check prerequisites
echo "Checking prerequisites..."

if ! command -v terraform &> /dev/null; then
    echo "Error: Terraform is not installed"
    exit 1
fi

if ! command -v aws &> /dev/null; then
    echo "Error: AWS CLI is not installed"
    exit 1
fi

if ! command -v python3 &> /dev/null; then
    echo "Error: Python 3 is not installed"
    exit 1
fi

echo "✓ Prerequisites check passed"
echo ""

# Build Lambda functions
echo "Building Lambda functions..."
bash scripts/build-lambdas.sh
echo ""

# Initialize Terraform
echo "Initializing Terraform..."
cd infrastructure
terraform init
echo ""

# Plan deployment
echo "Planning deployment..."
terraform plan -out=tfplan
echo ""

# Confirm deployment
read -p "Do you want to proceed with deployment? (yes/no): " confirm

if [ "$confirm" != "yes" ]; then
    echo "Deployment cancelled"
    exit 0
fi

# Apply deployment
echo "Deploying infrastructure..."
terraform apply tfplan
echo ""

# Get outputs
echo "=== Deployment Complete ==="
echo ""
terraform output

echo ""
echo "Next steps:"
echo "1. Set ALPHA_VANTAGE_KEY environment variable for market_data_collector Lambda"
echo "2. Prepare and deploy the Bedrock Agent (it may take a few minutes)"
echo "3. Monitor the CloudWatch dashboard for trading activity"
echo "4. Check logs in CloudWatch Logs for agent decisions"

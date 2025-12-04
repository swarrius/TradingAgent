#!/bin/bash

# Build Lambda deployment packages

set -e

echo "Building Lambda functions..."

# Function to build a Lambda package
build_lambda() {
    local function_name=$1
    local source_dir="lambda/${function_name}"
    local output_file="lambda/${function_name}.zip"
    
    echo "Building ${function_name}..."
    
    cd "${source_dir}"
    
    # Install dependencies if requirements.txt exists
    if [ -f "requirements.txt" ]; then
        pip install -r requirements.txt -t . --upgrade
    fi
    
    # Create zip file
    zip -r "../../${output_file}" . -x "*.pyc" -x "__pycache__/*"
    
    cd ../..
    
    echo "✓ ${function_name} built successfully"
}

# Build all Lambda functions
build_lambda "market_data_collector"
build_lambda "orchestrator"
build_lambda "action_group_handler"

echo ""
echo "All Lambda functions built successfully!"
echo "Ready for Terraform deployment."

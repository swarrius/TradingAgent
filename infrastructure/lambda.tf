# Lambda Functions

resource "aws_lambda_function" "market_data_collector" {
  filename         = "../lambda/market_data_collector.zip"
  function_name    = "${var.project_name}-market-collector-${var.environment}"
  role            = aws_iam_role.lambda_role.arn
  handler         = "index.handler"
  runtime         = "python3.12"
  timeout         = 60
  memory_size     = 256

  environment {
    variables = {
      BUCKET_NAME = aws_s3_bucket.trading_data.id
      ENVIRONMENT = var.environment
    }
  }
}

resource "aws_lambda_function" "orchestrator" {
  filename         = "../lambda/orchestrator.zip"
  function_name    = "${var.project_name}-orchestrator-${var.environment}"
  role            = aws_iam_role.lambda_role.arn
  handler         = "index.handler"
  runtime         = "python3.12"
  timeout         = 300
  memory_size     = 512

  environment {
    variables = {
      BUCKET_NAME           = aws_s3_bucket.trading_data.id
      PORTFOLIO_TABLE       = aws_dynamodb_table.portfolio.name
      TRADES_TABLE          = aws_dynamodb_table.trades.name
      BEDROCK_AGENT_ID      = aws_bedrockagent_agent.trading_agent.agent_id
      BEDROCK_AGENT_ALIAS_ID = aws_bedrockagent_agent_alias.trading_agent_alias.agent_alias_id
      MARKET_COLLECTOR_FUNCTION = aws_lambda_function.market_data_collector.function_name
    }
  }
}

resource "aws_lambda_function" "action_group_handler" {
  filename         = "../lambda/action_group_handler.zip"
  function_name    = "${var.project_name}-action-handler-${var.environment}"
  role            = aws_iam_role.lambda_role.arn
  handler         = "index.handler"
  runtime         = "python3.12"
  timeout         = 60
  memory_size     = 256

  environment {
    variables = {
      BUCKET_NAME      = aws_s3_bucket.trading_data.id
      PORTFOLIO_TABLE  = aws_dynamodb_table.portfolio.name
      TRADES_TABLE     = aws_dynamodb_table.trades.name
    }
  }
}

resource "aws_lambda_permission" "allow_scheduler" {
  statement_id  = "AllowExecutionFromScheduler"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.orchestrator.function_name
  principal     = "scheduler.amazonaws.com"
  source_arn    = aws_scheduler_schedule.daily_trading.arn
}

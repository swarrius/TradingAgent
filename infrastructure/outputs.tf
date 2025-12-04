output "bedrock_agent_id" {
  description = "Bedrock Agent ID"
  value       = aws_bedrockagent_agent.trading_agent.agent_id
}

output "bedrock_agent_alias_id" {
  description = "Bedrock Agent Alias ID"
  value       = aws_bedrockagent_agent_alias.trading_agent_alias.agent_alias_id
}

output "s3_bucket_name" {
  description = "S3 bucket for trading data"
  value       = aws_s3_bucket.trading_data.id
}

output "portfolio_table_name" {
  description = "DynamoDB portfolio table"
  value       = aws_dynamodb_table.portfolio.name
}

output "trades_table_name" {
  description = "DynamoDB trades table"
  value       = aws_dynamodb_table.trades.name
}

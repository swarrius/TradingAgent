# Bedrock Agent Configuration

resource "aws_iam_role" "bedrock_agent_role" {
  name = "${var.project_name}-bedrock-agent-role-${var.environment}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "bedrock.amazonaws.com"
      }
    }]
  })
}

resource "aws_iam_role_policy" "bedrock_agent_policy" {
  name = "bedrock-agent-policy"
  role = aws_iam_role.bedrock_agent_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "bedrock:InvokeModel"
        ]
        Resource = "arn:aws:bedrock:${var.aws_region}::foundation-model/anthropic.claude-3-5-sonnet-20241022-v2:0"
      },
      {
        Effect = "Allow"
        Action = [
          "lambda:InvokeFunction"
        ]
        Resource = aws_lambda_function.action_group_handler.arn
      }
    ]
  })
}

resource "aws_bedrockagent_agent" "trading_agent" {
  agent_name              = "${var.project_name}-trading-agent-${var.environment}"
  agent_resource_role_arn = aws_iam_role.bedrock_agent_role.arn
  foundation_model        = "anthropic.claude-3-5-sonnet-20241022-v2:0"
  
  instruction = <<-EOT
You are an autonomous investment trading agent specializing in USA, European, and Japanese markets.

Starting Capital: €1,000

Your responsibilities:
1. Analyze current market data across all three regions
2. Review your current portfolio holdings and performance
3. Make informed buy/sell decisions based on market trends and risk management
4. Execute simulated trades within budget constraints
5. Track and report performance metrics

Trading Rules:
- Starting capital: €1,000
- Maximum position size: 10% of portfolio per asset (€100 max initially)
- Stop loss: 5% below purchase price
- Take profit: 15% above purchase price
- Diversification: Maintain exposure across all three regions
- Risk management: Never exceed 70% portfolio allocation (€700 max in positions)

Decision-making approach:
- Consider technical indicators and market sentiment
- Balance risk and return objectives
- Maintain detailed reasoning for each trade
- Focus on long-term value creation
EOT

  prompt_override_configuration {
    prompt_configurations {
      prompt_type     = "PRE_PROCESSING"
      prompt_state    = "ENABLED"
      prompt_creation_mode = "DEFAULT"
      inference_configuration {
        temperature = 0.7
        top_p       = 0.9
        max_tokens  = 2048
      }
    }
  }
}

resource "aws_bedrockagent_agent_action_group" "trading_actions" {
  agent_id             = aws_bedrockagent_agent.trading_agent.agent_id
  agent_version        = "DRAFT"
  action_group_name    = "TradingActions"
  action_group_executor {
    lambda = aws_lambda_function.action_group_handler.arn
  }

  api_schema {
    payload = jsonencode({
      openapi = "3.0.0"
      info = {
        title   = "Trading Agent Actions"
        version = "1.0.0"
      }
      paths = {
        "/analyze-markets" = {
          post = {
            summary     = "Analyze current market conditions across USA, Europe, and Japan"
            description = "Retrieves and analyzes latest market data including prices, trends, and indicators"
            operationId = "analyzeMarkets"
            responses = {
              "200" = {
                description = "Market analysis results"
              }
            }
          }
        }
        "/get-portfolio" = {
          get = {
            summary     = "Get current portfolio holdings and performance"
            description = "Returns current positions, cash balance, and performance metrics"
            operationId = "getPortfolio"
            responses = {
              "200" = {
                description = "Portfolio data"
              }
            }
          }
        }
        "/execute-trade" = {
          post = {
            summary     = "Execute a simulated buy or sell trade"
            description = "Simulates trade execution and updates portfolio"
            operationId = "executeTrade"
            requestBody = {
              required = true
              content = {
                "application/json" = {
                  schema = {
                    type = "object"
                    properties = {
                      action = {
                        type = "string"
                        enum = ["BUY", "SELL"]
                      }
                      symbol = {
                        type = "string"
                      }
                      quantity = {
                        type = "number"
                      }
                      region = {
                        type = "string"
                        enum = ["USA", "EUROPE", "JAPAN"]
                      }
                    }
                    required = ["action", "symbol", "quantity", "region"]
                  }
                }
              }
            }
            responses = {
              "200" = {
                description = "Trade executed successfully"
              }
            }
          }
        }
        "/calculate-metrics" = {
          get = {
            summary     = "Calculate portfolio performance metrics"
            description = "Computes returns, Sharpe ratio, drawdown, and other metrics"
            operationId = "calculateMetrics"
            responses = {
              "200" = {
                description = "Performance metrics"
              }
            }
          }
        }
      }
    })
  }
}

resource "aws_bedrockagent_agent_alias" "trading_agent_alias" {
  agent_id         = aws_bedrockagent_agent.trading_agent.agent_id
  agent_alias_name = "production"
}

resource "aws_lambda_permission" "allow_bedrock" {
  statement_id  = "AllowBedrockInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.action_group_handler.function_name
  principal     = "bedrock.amazonaws.com"
  source_arn    = aws_bedrockagent_agent.trading_agent.agent_arn
}

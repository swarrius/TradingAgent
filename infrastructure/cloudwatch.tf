# CloudWatch Dashboard for Trading Metrics

resource "aws_cloudwatch_dashboard" "trading_dashboard" {
  dashboard_name = "${var.project_name}-dashboard-${var.environment}"

  dashboard_body = jsonencode({
    widgets = [
      {
        type = "metric"
        properties = {
          metrics = [
            ["AWS/Lambda", "Invocations", { stat = "Sum", label = "Orchestrator Invocations" }],
            [".", "Errors", { stat = "Sum", label = "Errors" }]
          ]
          period = 86400
          stat   = "Sum"
          region = var.aws_region
          title  = "Daily Trading Executions"
        }
      },
      {
        type = "log"
        properties = {
          query   = <<-EOT
            SOURCE '/aws/lambda/${var.project_name}-orchestrator-${var.environment}'
            | fields @timestamp, @message
            | filter @message like /Agent response/
            | sort @timestamp desc
            | limit 20
          EOT
          region  = var.aws_region
          title   = "Recent Agent Decisions"
        }
      },
      {
        type = "metric"
        properties = {
          metrics = [
            ["AWS/DynamoDB", "ConsumedReadCapacityUnits", { stat = "Sum" }],
            [".", "ConsumedWriteCapacityUnits", { stat = "Sum" }]
          ]
          period = 86400
          stat   = "Sum"
          region = var.aws_region
          title  = "DynamoDB Usage"
        }
      }
    ]
  })
}

# CloudWatch Log Groups
resource "aws_cloudwatch_log_group" "orchestrator_logs" {
  name              = "/aws/lambda/${aws_lambda_function.orchestrator.function_name}"
  retention_in_days = 7
}

resource "aws_cloudwatch_log_group" "market_collector_logs" {
  name              = "/aws/lambda/${aws_lambda_function.market_data_collector.function_name}"
  retention_in_days = 7
}

resource "aws_cloudwatch_log_group" "action_handler_logs" {
  name              = "/aws/lambda/${aws_lambda_function.action_group_handler.function_name}"
  retention_in_days = 7
}

# CloudWatch Alarms
resource "aws_cloudwatch_metric_alarm" "lambda_errors" {
  alarm_name          = "${var.project_name}-lambda-errors-${var.environment}"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "Errors"
  namespace           = "AWS/Lambda"
  period              = 86400
  statistic           = "Sum"
  threshold           = 5
  alarm_description   = "Alert when Lambda errors exceed threshold"
  treat_missing_data  = "notBreaching"

  dimensions = {
    FunctionName = aws_lambda_function.orchestrator.function_name
  }
}

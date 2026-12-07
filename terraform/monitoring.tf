# SNS topic for backup alerts

resource "aws_sns_topic" "backup_alerts" {

  name = "${var.project_name}-backup-alerts"

}

# Email subscription

resource "aws_sns_topic_subscription" "email_alert" {

  topic_arn = aws_sns_topic.backup_alerts.arn

  protocol = "email"

  endpoint = var.sns_email

}

# CloudWatch alarm for Lambda execution errors

resource "aws_cloudwatch_metric_alarm" "lambda_errors" {

  alarm_name = "${var.project_name}-lambda-errors"

  alarm_description = "Triggers when the backup monitoring Lambda fails"

  namespace = "AWS/Lambda"

  metric_name = "Errors"

  dimensions = {

    FunctionName = aws_lambda_function.backup_monitor.function_name

  }

  statistic = "Sum"

  period = 300

  evaluation_periods = 1

  datapoints_to_alarm = 1

  threshold = 1

  comparison_operator = "GreaterThanOrEqualToThreshold"

  treat_missing_data = "notBreaching"

  alarm_actions = [

    aws_sns_topic.backup_alerts.arn

  ]

  ok_actions = [

    aws_sns_topic.backup_alerts.arn

  ]

}


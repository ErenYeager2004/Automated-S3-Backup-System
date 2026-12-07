# IAM role assumed by EventBridge Scheduler
resource "aws_iam_role" "scheduler_role" {
  name = "${var.project_name}-scheduler-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "scheduler.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })
}
# Allow Scheduler to invoke our Lambda function
resource "aws_iam_role_policy" "scheduler_lambda_policy" {
  name = "${var.project_name}-scheduler-lambda-policy"
  role = aws_iam_role.scheduler_role.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "lambda:InvokeFunction"
      ]
      Resource = aws_lambda_function.backup_monitor.arn
    }]
  })
}
# Daily backup health check
resource "aws_scheduler_schedule" "backup_health_check" {
  name                         = "${var.project_name}-daily-health-check"
  description                  = "Checks S3 backup freshness every day"
  schedule_expression          = "cron(0 8 * * ? *)"
  schedule_expression_timezone = "Asia/Kolkata"
  flexible_time_window {
    mode = "OFF"
  }
  target {
    arn      = aws_lambda_function.backup_monitor.arn
    role_arn = aws_iam_role.scheduler_role.arn
    input    = "{}"
  }
  depends_on = [
    aws_iam_role_policy.scheduler_lambda_policy
  ]
}

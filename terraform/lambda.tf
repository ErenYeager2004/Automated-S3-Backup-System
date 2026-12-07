resource "aws_iam_role" "lambda_backup_role" {
  name = "${var.project_name}-lambda-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "lambda.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })
}
# Allow Lambda to list objects in the backup bucket
resource "aws_iam_role_policy" "lambda_s3_policy" {
  name = "${var.project_name}-lambda-s3-policy"
  role = aws_iam_role.lambda_backup_role.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "s3:ListBucket"
      ]
      Resource = aws_s3_bucket.backup.arn
    }]
  })
}
# Allow Lambda to write logs to CloudWatch
resource "aws_iam_role_policy_attachment" "lambda_logs" {
  role       = aws_iam_role.lambda_backup_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}
# CloudWatch log group
resource "aws_cloudwatch_log_group" "lambda_logs" {
  name              = "/aws/lambda/${var.project_name}-backup-monitor"
  retention_in_days = 14
}
# Lambda function
resource "aws_lambda_function" "backup_monitor" {
  function_name    = "${var.project_name}-backup-monitor"
  role             = aws_iam_role.lambda_backup_role.arn
  handler          = "lambda_func.lambda_handler"
  runtime          = "python3.12"
  filename         = "${path.module}/../lambda/func.zip"
  source_code_hash = filebase64sha256("${path.module}/../lambda/func.zip")
  timeout          = 30
  environment {
    variables = {
      BUCKET_NAME          = aws_s3_bucket.backup.bucket
      MAX_BACKUP_AGE_HOURS = "24"
    }
  }
  depends_on = [
    aws_iam_role_policy.lambda_s3_policy,
    aws_iam_role_policy_attachment.lambda_logs,
    aws_cloudwatch_log_group.lambda_logs
  ]
}

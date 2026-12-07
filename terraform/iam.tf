
# IAM Role for EC2

resource "aws_iam_role" "ec2_backup_role" {
  name = "${var.project_name}-ec2-role"

  # Trust policy: allows EC2 to assume this role
  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Principal = {
          Service = "ec2.amazonaws.com"
        }

        Action = "sts:AssumeRole"
      }
    ]
  })
}

# Least-privilege S3 permissions

resource "aws_iam_policy" "s3_backup_policy" {
  name = "${var.project_name}-s3-policy"

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Action = [
          "s3:PutObject",
          "s3:GetObject",
          "s3:ListBucket"
        ]

        Resource = [
          aws_s3_bucket.backup.arn,
          "${aws_s3_bucket.backup.arn}/*"
        ]
      }
    ]
  })
}

# Attach policy to IAM Role

resource "aws_iam_role_policy_attachment" "backup_policy_attachment" {
  role       = aws_iam_role.ec2_backup_role.name
  policy_arn = aws_iam_policy.s3_backup_policy.arn
}

# Create Instance Profile

resource "aws_iam_instance_profile" "ec2_backup_profile" {
  name = "${var.project_name}-instance-profile"
  role = aws_iam_role.ec2_backup_role.name
}


variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-south-1"
}

variable "project_name" {
  description = "Project name"
  type        = string
  default     = "automated-s3-backup"
}

variable "bucket_name" {
  description = "Globally unique S3 bucket name"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.micro"
}

variable "sns_email" {
  description = "Email addr for backup failed notification"
  type        = string
}

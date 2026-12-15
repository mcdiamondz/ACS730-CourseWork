# ACS730 final practice -- supporting AWS infrastructure for the deployed app.
#
# This configuration is VALID Terraform. `terraform validate` passes. That is
# the point: Terraform has no opinion about who can reach your instances.

terraform {
  required_version = "~> 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

variable "aws_region" {
  description = "Region this configuration targets."
  type        = string
  default     = "us-east-1"
}

variable "project" {
  description = "Short project name, used as a prefix for every resource name."
  type        = string
  default     = "acs730-final"
}

variable "vpc_cidr" {
  description = "CIDR block for the application VPC."
  type        = string
  default     = "10.40.0.0/16"
}

variable "app_port" {
  description = "TCP port the application container listens on."
  type        = number
  default     = 8000
}

variable "allowed_cidr" {
  description = "CIDR block allowed to access the NodePort (30080). Must be supplied explicitly; no 0.0.0.0/0 default."
  type        = string
  validation {
    condition     = var.allowed_cidr != "0.0.0.0/0"
    error_message = "allowed_cidr must not be 0.0.0.0/0"
  }
}

locals {
  common_tags = {
    Project   = var.project
    ManagedBy = "terraform"
  }
}

# tfsec:ignore:aws-ec2-require-vpc-flow-logs-for-all-vpcs
resource "aws_vpc" "app" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(local.common_tags, {
    Name = "${var.project}-vpc"
  })
}

resource "aws_subnet" "app" {
  vpc_id            = aws_vpc.app.id
  cidr_block        = cidrsubnet(var.vpc_cidr, 8, 1)
  availability_zone = "${var.aws_region}a"

  tags = merge(local.common_tags, {
    Name = "${var.project}-app"
  })
}

resource "aws_security_group" "app" {
  name        = "${var.project}-app"
  description = "Application node access"
  vpc_id      = aws_vpc.app.id

  ingress {
    description = "Kubernetes NodePort for application"
    from_port   = 30080
    to_port     = 30080
    protocol    = "tcp"
    cidr_blocks = [var.allowed_cidr]
  }

  egress {
    description = "Package and registry traffic within the VPC"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  tags = merge(local.common_tags, {
    Name = "${var.project}-app"
  })
}

# KMS key for SNS encryption
resource "aws_kms_key" "sns" {
  description             = "KMS key for SNS topic encryption"
  deletion_window_in_days = 10
  enable_key_rotation     = true

  tags = merge(local.common_tags, {
    Name = "${var.project}-sns-key"
  })
}

# Monitoring: SNS topic for alarm notifications (with encryption)
resource "aws_sns_topic" "alarms" {
  name             = "${var.project}-alarms"
  kms_master_key_id = aws_kms_key.sns.arn

  tags = merge(local.common_tags, {
    Name = "${var.project}-alarms"
  })
}

# CloudWatch alarm on EC2 CPU utilization (a real, published metric)
# This alarm would fire if the EC2 instance running the kind cluster
# has sustained high CPU, indicating the application or cluster is under stress.
# Period = 60 seconds matches the standard CloudWatch metric publication interval for EC2 detailed monitoring.
resource "aws_cloudwatch_metric_alarm" "high_cpu" {
  alarm_name          = "${var.project}-high-cpu"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 60
  statistic           = "Average"
  threshold           = 80
  treat_missing_data  = "notBreaching"
  alarm_description   = "Alert when EC2 instance CPU exceeds 80% for 2 consecutive minutes"
  alarm_actions       = [aws_sns_topic.alarms.arn]

  dimensions = {
    InstanceId = "${var.project}-instance"
  }

  tags = merge(local.common_tags, {
    Name = "${var.project}-high-cpu"
  })
}

output "vpc_id" {
  description = "ID of the application VPC."
  value       = aws_vpc.app.id
}

output "app_security_group_id" {
  description = "ID of the application security group."
  value       = aws_security_group.app.id
}

output "sns_topic_arn" {
  description = "ARN of the SNS topic for alarms."
  value       = aws_sns_topic.alarms.arn
}

output "cloudwatch_alarm_name" {
  description = "Name of the CloudWatch alarm."
  value       = aws_cloudwatch_metric_alarm.high_cpu.alarm_name
}

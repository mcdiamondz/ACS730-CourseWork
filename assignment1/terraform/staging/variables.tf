variable "aws_region" {
  description = "Region to build in."
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  description = "Environment name (dev, staging, prod). Used for naming and tags."
  type        = string
  default     = "staging"
  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be one of: dev, staging, prod"
  }
}

variable "project" {
  description = "Name prefix for every resource."
  type        = string
  default     = "acs730-a1"
}

variable "owner" {
  description = "Your Seneca username. Tagged onto everything."
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC."
  type        = string
  default     = "10.42.0.0/16"
}

variable "instance_type" {
  description = "Instance type for the web server."
  type        = string
  default     = "t3.micro"
}

variable "instance_count" {
  description = "Number of web server instances."
  type        = number
  default     = 1
}

variable "create_artifact_bucket" {
  description = "Create the optional artifact bucket."
  type        = bool
  default     = false
}

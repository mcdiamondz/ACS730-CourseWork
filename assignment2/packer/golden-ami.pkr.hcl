packer {
  required_plugins {
    amazon = {
      source  = "github.com/hashicorp/amazon"
      version = "~> 1.0"
    }
  }
}

variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "instance_type" {
  type    = string
  default = "t3.micro"
}

variable "owner" {
  type    = string
  default = "amibifa"
}

locals {
  timestamp = formatdate("YYYYMMDD-HHmmss", timestamp())
  ami_name  = "acs730-a2-${var.owner}-golden-${local.timestamp}"
}

source "amazon-ebs" "golden_ami" {
  region           = var.aws_region
  instance_type    = var.instance_type
  source_ami_filter {
    filters = {
      name                = "al2023-ami-2023.*-kernel-6.1-x86_64"
      virtualization-type = "hvm"
    }
    most_recent = true
    owners      = ["amazon"]
  }
  ssh_username = "ec2-user"
  ami_name     = local.ami_name
  tags = {
    Name        = local.ami_name
    Project     = "acs730-a2"
    Owner       = var.owner
    Environment = "golden"
    ManagedBy   = "packer"
  }
  iam_instance_profile = "LabInstanceProfile"
}

build {
  sources = ["source.amazon-ebs.golden_ami"]
  
  provisioner "shell" {
    inline = [
      "echo Updating system and installing nginx...",
      "sudo dnf -y update",
      "sudo dnf -y install nginx",
      "sudo systemctl enable nginx",
      "echo \"<h1>ACS730 Assignment 2 - Golden AMI</h1><p>Pre-baked with Packer</p>\" | sudo tee /usr/share/nginx/html/index.html",
      "sudo systemctl start nginx",
      "echo Verifying nginx is running...",
      "sudo systemctl is-active nginx",
      "curl -f http://localhost/ || exit 1",
      "echo Golden AMI verification successful!"
    ]
  }
  
  post-processor "manifest" {
    output = "manifest.json"
    strip_path = true
  }
}

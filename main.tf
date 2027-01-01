terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region                      = "us-east-1"
  access_key                  = "test"
  secret_key                  = "test"
  skip_credentials_validation = true
  skip_requesting_account_id  = true

  endpoints {
    ec2 = "http://localhost:4566"
  }
}

resource "aws_key_pair" "lab" {
  key_name   = "provisioner-lab-key"
  public_key = file("${path.module}/floci-ec2-key.pub")
}

resource "aws_instance" "web" {
  ami           = "ami-amazonlinux2023"
  instance_type = "t2.micro"
  key_name      = aws_key_pair.lab.key_name

  tags = {
    Name = "provisioner-lab-web"
  }
}


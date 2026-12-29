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

resource "terraform_data" "configure_web" {
  triggers_replace = [
    aws_instance.web.id,
    filesha256("${path.module}/nginx.conf")
  ]

  connection {
    type        = "ssh"
    user        = "root"
    host        = "127.0.0.1"
    port        = 2200
    private_key = file("${path.module}/floci-ec2-key")
    timeout     = "5m"
  }

  provisioner "remote-exec" {
    inline = [
      "dnf install -y nginx",
      "mkdir -p /etc/nginx/conf.d"
    ]
  }

  provisioner "file" {
    source      = "${path.module}/nginx.conf"
    destination = "/etc/nginx/conf.d/default.conf"
  }

  provisioner "remote-exec" {
    inline = [
      "nginx -t",
      "if [ -s /run/nginx.pid ] && kill -0 \"$(cat /run/nginx.pid)\" 2>/dev/null; then nginx -s reload; else rm -f /run/nginx.pid; nginx; fi"
    ]
  }
}

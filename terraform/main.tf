terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

# Provider for server region
provider "aws" {
  alias  = "server"
  region = var.server_region
}

# Provider for client region
provider "aws" {
  alias  = "client"
  region = var.client_region
}

# ==================== SERVER REGION ====================

# Get Ubuntu AMI in server region
data "aws_ami" "ubuntu_server" {
  provider    = aws.server
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
}

# Get default VPC in server region
data "aws_vpc" "server" {
  provider = aws.server
  default  = true
}

# Get subnet in server region (optionally in specific AZ)
data "aws_subnets" "server" {
  provider = aws.server

  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.server.id]
  }

  dynamic "filter" {
    for_each = var.server_az != "" ? [1] : []
    content {
      name   = "availability-zone"
      values = [var.server_az]
    }
  }
}

resource "aws_key_pair" "server" {
  provider   = aws.server
  key_name   = "latency-server-key"
  public_key = file(var.public_key_path)
}

resource "aws_security_group" "server" {
  provider = aws.server
  vpc_id   = data.aws_vpc.server.id
  name     = "latency-test-server"

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port        = 0
    to_port          = 0
    protocol         = "-1"
    cidr_blocks      = ["0.0.0.0/0"]
    ipv6_cidr_blocks = ["::/0"]
  }
}

resource "aws_instance" "server" {
  provider                    = aws.server
  ami                         = data.aws_ami.ubuntu_server.id
  instance_type               = var.instance_type
  subnet_id                   = data.aws_subnets.server.ids[0]
  associate_public_ip_address = true
  key_name                    = aws_key_pair.server.key_name
  vpc_security_group_ids      = [aws_security_group.server.id]
  user_data = <<-EOF
    #!/bin/bash
    sudo apt update
    sudo apt install -y build-essential
    su - ubuntu -c '
      curl https://sh.rustup.rs -sSf | sh -s -- -y
      echo "source ~/.cargo/env" >> ~/.profile
    '
  EOF
  tags = {
    Name = "server"
  }
}

# ==================== CLIENT REGION ====================

# Get Ubuntu AMI in client region
data "aws_ami" "ubuntu_client" {
  provider    = aws.client
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
}

# Get default VPC in client region
data "aws_vpc" "client" {
  provider = aws.client
  default  = true
}

# Get subnet in client region (optionally in specific AZ)
data "aws_subnets" "client" {
  provider = aws.client

  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.client.id]
  }

  dynamic "filter" {
    for_each = var.client_az != "" ? [1] : []
    content {
      name   = "availability-zone"
      values = [var.client_az]
    }
  }
}

resource "aws_key_pair" "client" {
  provider   = aws.client
  key_name   = "latency-client-key"
  public_key = file(var.public_key_path)
}

resource "aws_security_group" "client" {
  provider = aws.client
  vpc_id   = data.aws_vpc.client.id
  name     = "latency-test-client"

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port        = 0
    to_port          = 0
    protocol         = "-1"
    cidr_blocks      = ["0.0.0.0/0"]
    ipv6_cidr_blocks = ["::/0"]
  }
}

resource "aws_instance" "client" {
  provider                    = aws.client
  ami                         = data.aws_ami.ubuntu_client.id
  instance_type               = var.instance_type
  subnet_id                   = data.aws_subnets.client.ids[0]
  associate_public_ip_address = true
  key_name                    = aws_key_pair.client.key_name
  vpc_security_group_ids      = [aws_security_group.client.id]
  user_data = <<-EOF
    #!/bin/bash
    sudo apt update
    sudo apt install -y build-essential
    su - ubuntu -c '
      curl https://sh.rustup.rs -sSf | sh -s -- -y
      echo "source ~/.cargo/env" >> ~/.profile
    '
  EOF
  tags = {
    Name = "client"
  }
}

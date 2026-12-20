terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
  }
}

data "aws_availability_zones" "default" {}

data "aws_ssm_parameter" "amazon_linux_2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}


resource "aws_key_pair" "default" {
  public_key = var.public_key
}

resource "aws_vpc_peering_connection_accepter" "client" {
  vpc_peering_connection_id = var.vpc_peering_connection
  auto_accept               = true
}
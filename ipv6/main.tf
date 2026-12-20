provider "aws" {
  region = "us-east-1"

  default_tags {
    tags = {
      Name = "ipv6"
    }
  }
}

resource "aws_vpc" "default" {

  cidr_block = "10.0.0.0/16"

  enable_dns_support   = true
  enable_dns_hostnames = true

  assign_generated_ipv6_cidr_block = true
}

resource "aws_subnet" "default" {
  vpc_id                                         = aws_vpc.default.id
  availability_zone                              = "us-east-1a"
  ipv6_cidr_block                                = cidrsubnet(aws_vpc.default.ipv6_cidr_block, 8, 1)
  ipv6_native                                    = true
  assign_ipv6_address_on_creation                = true
  enable_resource_name_dns_aaaa_record_on_launch = true
}


resource "aws_internet_gateway" "default" {
  vpc_id = aws_vpc.default.id
}

resource "aws_route_table" "default" {
  vpc_id = aws_vpc.default.id

  route {
    ipv6_cidr_block = "::/0"
    gateway_id      = aws_internet_gateway.default.id
  }
}

resource "aws_route_table_association" "default" {
  route_table_id = aws_route_table.default.id
  subnet_id      = aws_subnet.default.id
}


data "aws_ssm_parameter" "ecs_amazon_linux_2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

variable "public_key" {
  type = string
}

resource "aws_key_pair" "default" {
  key_name   = "ipv6"
  public_key = var.public_key
}

resource "aws_instance" "default" {

  subnet_id     = aws_subnet.default.id
  ami           = data.aws_ssm_parameter.ecs_amazon_linux_2023.value
  instance_type = "t3.small"

  vpc_security_group_ids = [aws_security_group.default.id]

  key_name = aws_key_pair.default.key_name

  user_data = <<-EOF
    #!/bin/bash
    dnf update -y
    dnf install -y nginx
    systemctl start nginx
    systemctl enable nginx
  EOF
}

resource "aws_security_group" "default" {
  vpc_id = aws_vpc.default.id
}

resource "aws_security_group_rule" "ingress" {
  security_group_id = aws_security_group.default.id

  type     = "ingress"
  protocol = "-1"

  ipv6_cidr_blocks = ["::/0"]

  from_port = 0
  to_port   = 0
}

resource "aws_security_group_rule" "egress_all" {
  security_group_id = aws_security_group.default.id

  type = "egress"

  from_port = 0
  to_port   = 0
  protocol  = "-1"

  ipv6_cidr_blocks = ["::/0"]
}

resource "aws_security_group_rule" "ingress_ipv4" {
  security_group_id = aws_security_group.default.id

  type     = "ingress"
  protocol = "-1"

  cidr_blocks = ["0.0.0.0/0"]

  from_port = 0
  to_port   = 0
}

resource "aws_security_group_rule" "egress_all_ipv4" {
  security_group_id = aws_security_group.default.id

  type = "egress"

  from_port = 0
  to_port   = 0
  protocol  = "-1"

  cidr_blocks = ["0.0.0.0/0"]

}

output "instance_ipv6_address" {
  value = aws_instance.default.ipv6_addresses[0]
}


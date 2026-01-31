# --- AMI (Amazon Linux 2023) ---
data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }
  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

locals {
  user_data = <<-EOF
    #!/bin/bash
    set -euxo pipefail
    dnf update -y
    dnf install -y nginx
    systemctl enable nginx
    systemctl start nginx
  EOF
}

# --- EC2 instances (one per private subnet) ---
resource "aws_instance" "web" {
  for_each = { for idx, sid in var.private_subnet_ids : idx => sid }

  ami                    = data.aws_ami.al2023.id
  instance_type          = "t3.micro"
  subnet_id              = each.value
  vpc_security_group_ids = [var.web_sg_id]
  key_name               = var.key_name
  user_data              = local.user_data

  tags = merge(var.common_tags, {
    Name = format("%s-web-%02d", var.project, tonumber(each.key) + 1)
  })
}

# --- EC2 Instance Connect Endpoints (one per private subnet) ---
resource "aws_ec2_instance_connect_endpoint" "this" {
  for_each = { for idx, sid in var.private_subnet_ids : idx => sid }

  subnet_id          = each.value
  security_group_ids = [var.eice_sg_id]
  preserve_client_ip = true

  tags = merge(var.common_tags, {
    Name = format("%s-eice-%02d", var.project, tonumber(each.key) + 1)
  })
}

# --- ALB ---
resource "aws_lb" "this" {
  name               = "${var.project}-elb"
  load_balancer_type = "application"
  internal           = false

  security_groups = [var.alb_sg_id]
  subnets         = var.public_subnet_ids

  tags = merge(var.common_tags, { Name = "${var.project}-elb" })
}

resource "aws_lb_target_group" "web" {
  name        = "${var.project}-tg-web"
  port        = 80
  protocol    = "HTTP"
  vpc_id      = var.vpc_id
  target_type = "instance"

  health_check {
    protocol = "HTTP"
    path     = "/"
    port     = "traffic-port"
  }

  tags = merge(var.common_tags, { Name = "${var.project}-tg-web" })
}

resource "aws_lb_target_group_attachment" "web" {
  for_each = aws_instance.web

  target_group_arn = aws_lb_target_group.web.arn
  target_id        = each.value.id
  port             = 80
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.this.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.web.arn
  }
}
# ALB SG: Internet -> 80
resource "aws_security_group" "alb" {
  name        = "${var.project}-sg-elb"
  description = "ALB security group"
  vpc_id      = var.vpc_id

  ingress {
    description = "HTTP from Internet"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "all outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.common_tags, { Name = "${var.project}-sg-elb" })
}

# EIC Endpoint SG: your IP -> 22
resource "aws_security_group" "eice" {
  name        = "${var.project}-sg-eice"
  description = "EC2 Instance Connect Endpoint security group"
  vpc_id      = var.vpc_id

  ingress {
    description = "SSH to EIC Endpoint"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.ssh_ingress_cidr]
  }

  # Cycle回避のため egress は広め（必要なら将来 aws_security_group_rule 分離で絞る）
  egress {
    description = "all outbound (avoid terraform cycle)"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.common_tags, { Name = "${var.project}-sg-eice" })
}

# Web SG: 80 from ALB, 22 from EIC Endpoint
resource "aws_security_group" "web" {
  name        = "${var.project}-sg-web"
  description = "Web instances security group"
  vpc_id      = var.vpc_id

  ingress {
    description     = "HTTP from ALB only"
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  ingress {
    description     = "SSH from EIC Endpoint SG"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.eice.id]
  }

  egress {
    description = "all outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.common_tags, { Name = "${var.project}-sg-web" })
}
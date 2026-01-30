############################
# ローカル変数（設計値を集約）
############################
locals {
  name_prefix = var.project

  # VPC CIDR（備忘録: 10.0.0.0/16）
  vpc_cidr = "10.0.0.0/16"

  # マルチAZ構成（備忘録: 1a, 1c）
  az_a = "ap-northeast-1a"
  az_c = "ap-northeast-1c"

  # サブネットCIDR（備忘録の値を踏襲）
  public_1a_cidr  = "10.0.0.0/20"
  public_1c_cidr  = "10.0.16.0/20"
  private_1a_cidr = "10.0.64.0/20"
  private_1c_cidr = "10.0.80.0/20"

  # 全リソース共通タグ
  common_tags = {
    Project = var.project
  }
}

#############################################
# AMI（Amazon Linux 2023）を最新から取得
#############################################
# 固定AMI IDではなく、フィルタで最新を取ることで
# 新しいパッチが出たときに追従しやすい（ただし再適用で差分が出る可能性あり）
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

############################
# VPC
############################
resource "aws_vpc" "this" {
  cidr_block = local.vpc_cidr

  # ALBなどのDNS名解決に必要になることが多いので有効化
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-vpc"
  })
}

############################
# Subnets（Public / Private）
############################
# Public subnetはインターネット向け（ALB, NAT Gateway等を置く）
resource "aws_subnet" "public_1a" {
  vpc_id                  = aws_vpc.this.id
  cidr_block              = local.public_1a_cidr
  availability_zone       = local.az_a
  map_public_ip_on_launch = true # PublicサブネットのEC2等が自動でPublic IPを持てる

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-subnet-public-01"
  })
}

resource "aws_subnet" "public_1c" {
  vpc_id                  = aws_vpc.this.id
  cidr_block              = local.public_1c_cidr
  availability_zone       = local.az_c
  map_public_ip_on_launch = true

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-subnet-public-02"
  })
}

# Private subnetはインターネットから直接到達させない（Webサーバ等を置く）
resource "aws_subnet" "private_1a" {
  vpc_id            = aws_vpc.this.id
  cidr_block        = local.private_1a_cidr
  availability_zone = local.az_a

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-subnet-private-01"
  })
}

resource "aws_subnet" "private_1c" {
  vpc_id            = aws_vpc.this.id
  cidr_block        = local.private_1c_cidr
  availability_zone = local.az_c

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-subnet-private-02"
  })
}

############################
# Internet Gateway（Public用）
############################
resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-igw"
  })
}

############################################
# Route table（Public）: 0.0.0.0/0 -> IGW
############################################
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-rt-public"
  })
}

resource "aws_route" "public_default" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.this.id
}

# Public subnet 2つを同じPublicルートテーブルに紐付け
resource "aws_route_table_association" "public_1a" {
  subnet_id      = aws_subnet.public_1a.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "public_1c" {
  subnet_id      = aws_subnet.public_1c.id
  route_table_id = aws_route_table.public.id
}

############################################
# NAT Gateway（Private subnetのアウトバウンド用）
############################################
# NATはAZごとに作る（片AZ障害時に他AZが巻き込まれにくい + AZ間転送料回避）
# NATはコストが高いので「学習用・検証用は不要なら削る」選択もアリ

# NAT GatewayはEIPが必須
resource "aws_eip" "nat_1a" {
  domain = "vpc"
  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-eip-nat-01"
  })
}

resource "aws_eip" "nat_1c" {
  domain = "vpc"
  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-eip-nat-02"
  })
}

# NAT GatewayはPublic subnetに配置する（IGW経由で外へ出るため）
resource "aws_nat_gateway" "nat_1a" {
  allocation_id = aws_eip.nat_1a.id
  subnet_id     = aws_subnet.public_1a.id

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-ngw-01"
  })

  # IGW作成前にNATを作ろうとして失敗しないよう依存を明示
  depends_on = [aws_internet_gateway.this]
}

resource "aws_nat_gateway" "nat_1c" {
  allocation_id = aws_eip.nat_1c.id
  subnet_id     = aws_subnet.public_1c.id

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-ngw-02"
  })

  depends_on = [aws_internet_gateway.this]
}

####################################################
# Route tables（Private）: 0.0.0.0/0 -> NAT（AZ別）
####################################################
resource "aws_route_table" "private_1a" {
  vpc_id = aws_vpc.this.id

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-rt-private-01"
  })
}

resource "aws_route" "private_1a_default" {
  route_table_id         = aws_route_table.private_1a.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.nat_1a.id
}

resource "aws_route_table_association" "private_1a" {
  subnet_id      = aws_subnet.private_1a.id
  route_table_id = aws_route_table.private_1a.id
}

resource "aws_route_table" "private_1c" {
  vpc_id = aws_vpc.this.id

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-rt-private-02"
  })
}

resource "aws_route" "private_1c_default" {
  route_table_id         = aws_route_table.private_1c.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.nat_1c.id
}

resource "aws_route_table_association" "private_1c" {
  subnet_id      = aws_subnet.private_1c.id
  route_table_id = aws_route_table.private_1c.id
}

############################
# Security Groups
############################
# ALB用: インターネットからHTTP(80)を受ける
resource "aws_security_group" "alb" {
  name        = "${local.name_prefix}-sg-elb"
  description = "ALB security group"
  vpc_id      = aws_vpc.this.id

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

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-sg-elb"
  })
}

# Web(EC2)用:
# - HTTP(80)はALBからのみ
# - SSH(22)はEC2 Instance Connect Endpointからのみ（Direct SSH公開を避ける）
resource "aws_security_group" "web" {
  name        = "${local.name_prefix}-sg-web"
  description = "Web instances security group"
  vpc_id      = aws_vpc.this.id

  ingress {
    description     = "HTTP from ALB only"
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  ingress {
    description     = "SSH from EC2 Instance Connect Endpoint SG"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.eice.id]
  }

  egress {
    description = "all outbound (via NAT)"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-sg-web"
  })
}

# EC2 Instance Connect Endpoint用:
# - ingress: あなた(ssh_ingress_cidr) -> EIC Endpoint へ22を許可
# - egress: 依存サイクルを避けるため "0.0.0.0/0"（ここをweb SG参照にするとCycleになりがち）
resource "aws_security_group" "eice" {
  name        = "${local.name_prefix}-sg-eice"
  description = "EC2 Instance Connect Endpoint security group"
  vpc_id      = aws_vpc.this.id

  ingress {
    description = "SSH to EIC Endpoint (tighten source CIDR in real env)"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.ssh_ingress_cidr]
  }

  egress {
    description = "all outbound (avoid terraform cycle)"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-sg-eice"
  })
}

############################################
# EC2 Instance Connect Endpoint（EIC Endpoint）
############################################
# 「プライベートサブネット内のEC2へ、踏み台なしで安全にSSHする」ためのAWS機能
# ここで作るのは VPC Endpoint(Interface) ではなく EIC Endpoint。
resource "aws_ec2_instance_connect_endpoint" "eice_1a" {
  subnet_id          = aws_subnet.private_1a.id
  security_group_ids = [aws_security_group.eice.id]
  preserve_client_ip = true

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-eice-01"
  })
}

resource "aws_ec2_instance_connect_endpoint" "eice_1c" {
  subnet_id          = aws_subnet.private_1c.id
  security_group_ids = [aws_security_group.eice.id]
  preserve_client_ip = true

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-eice-02"
  })
}

############################################
# EC2 Instances（Amazon Linux 2023 + nginx）
############################################
# UserDataでnginxを自動インストール・起動（備忘録手順を自動化）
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

resource "aws_instance" "web_1a" {
  ami                    = data.aws_ami.al2023.id
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.private_1a.id
  vpc_security_group_ids = [aws_security_group.web.id]

  # 既存キーペア名を参照（pemファイルの取り扱いはTerraform外）
  key_name = var.key_name

  user_data = local.user_data

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-web-01"
  })
}

resource "aws_instance" "web_1c" {
  ami                    = data.aws_ami.al2023.id
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.private_1c.id
  vpc_security_group_ids = [aws_security_group.web.id]
  key_name               = var.key_name

  user_data = local.user_data

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-web-02"
  })
}

############################
# ALB（Application Load Balancer）
############################
# インターネット向け（public subnetsに配置）
resource "aws_lb" "this" {
  name               = "${local.name_prefix}-elb"
  load_balancer_type = "application"
  internal           = false

  security_groups = [aws_security_group.alb.id]
  subnets         = [aws_subnet.public_1a.id, aws_subnet.public_1c.id]

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-elb"
  })
}

# ターゲットグループ（EC2インスタンス2台を登録）
resource "aws_lb_target_group" "web" {
  name        = "${local.name_prefix}-tg-web"
  port        = 80
  protocol    = "HTTP"
  vpc_id      = aws_vpc.this.id
  target_type = "instance"

  # nginxのデフォルトページを想定し / でヘルスチェック
  health_check {
    protocol = "HTTP"
    path     = "/"
    port     = "traffic-port"
  }

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-tg-web"
  })
}

resource "aws_lb_target_group_attachment" "web_1a" {
  target_group_arn = aws_lb_target_group.web.arn
  target_id        = aws_instance.web_1a.id
  port             = 80
}

resource "aws_lb_target_group_attachment" "web_1c" {
  target_group_arn = aws_lb_target_group.web.arn
  target_id        = aws_instance.web_1c.id
  port             = 80
}

# Listener（HTTP:80）
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.this.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.web.arn
  }
}
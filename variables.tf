# AWSリージョン
variable "aws_region" {
  type    = string
  default = "ap-northeast-1"
}

# リソース命名のプレフィックス（Nameタグなどに使う）
# 例: sample-vpc, sample-subnet-... の "sample" 部分
variable "project" {
  type    = string
  default = "sample"
}

# EC2で使用する既存のキーペア名
# セキュリティ上の理由から default は設定しない
# 値は terraform.tfvars などの外部ファイルから与える
variable "key_name" {
  type        = string
  description = "Existing EC2 key pair name (provided via tfvars, not committed to git)"
}

# EC2 Instance Connect Endpoint へのSSH接続を許可する送信元CIDR
# 本番では自分の固定IP/32に絞ることを推奨
# 例: "203.0.113.10/32"
variable "ssh_ingress_cidr" {
  type    = string
  default = "0.0.0.0/0"
}
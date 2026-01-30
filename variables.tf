variable "aws_region" {
  type    = string
  default = "ap-northeast-1"
}

variable "project" {
  type    = string
  default = "sample"
}

# 既存のキーペア名を指定（pemファイル自体はTerraformで作れません）
variable "key_name" {
  type    = string
  default = "venv-django-2"
}

# できれば自分のグローバルIP/32に絞ってください（例: "203.0.113.10/32"）
variable "ssh_ingress_cidr" {
  type    = string
  default = "0.0.0.0/0"
}
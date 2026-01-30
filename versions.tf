terraform {
  # Terraform本体の最低バージョン。
  # チーム開発やCIでの事故（古いTerraformでapplyされる等）を防ぐために固定します。
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source = "hashicorp/aws"
      # AWS Providerは破壊的変更が入りうるので、最低バージョンを定義。
      version = ">= 5.19.0"
    }
  }
}

provider "aws" {
  # 東京リージョン（ap-northeast-1）をvariablesで指定できるようにする
  region = var.aws_region
}
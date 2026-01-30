# terraform-ec2-alb-vpc-sample

## 概要

AWS上に「マルチAZのVPC + Public/Private Subnet + NAT + EC2(nginx) + ALB」をTerraformで構築するサンプルです。

- VPC: 10.0.0.0/16
- AZ: ap-northeast-1a / ap-northeast-1c
- Public Subnet: 2つ（ALB/NAT配置）
- Private Subnet: 2つ（EC2配置）
- NAT Gateway: AZごとに1つ（Private→Internetのアウトバウンド用）
- EC2: 2台（Amazon Linux 2023 / t3.micro / nginxをUserDataで自動起動）
- ALB: Internet-facing / HTTP:80 / TargetGroupにEC2 2台を登録
- EC2 Instance Connect Endpoint: Private Subnetに2つ（踏み台なしSSH用）

## 前提条件

- Terraform >= 1.5
- AWS Provider >= 5.19
- AWS認証情報がローカルに設定済み
  - 例: `aws configure` または環境変数 `AWS_ACCESS_KEY_ID` 等
- EC2キーペアが事前に作成済み（Terraformはpemファイルを生成しません）
  - `terraform.tfvars` を作成し `key_name` にキーペア名を指定します

    ```txt
    key_name = "sample-ssh"
    ```

## 変数（最低限）

- `aws_region` : デフォルト `ap-northeast-1`
- `project` : リソース命名の接頭辞（例: sample）
- `key_name` : 既存キーペア名
- `ssh_ingress_cidr` : EIC EndpointへSSH許可する送信元CIDR
  - 本番推奨: あなたのグローバルIP/32（例: "203.0.113.10/32"）

## 実行手順

### 1) 初期化

```bash
terraform init
````

### 2) 事前確認（推奨）

```bash
terraform fmt -recursive
terraform validate
terraform plan
```

### 3) 作成

```bash
terraform apply
```

### 4) 動作確認

apply後に出力される `alb_dns_name` にブラウザでアクセスします。

例:

```txt
http://<alb_dns_name>
```

nginxのデフォルトページが表示されれば成功です。

## セキュリティ設計メモ

- EC2のHTTP(80)はALBからの通信のみ許可
- SSH(22)はEC2 Instance Connect Endpoint経由のみを想定
- `ssh_ingress_cidr` は必ず絞る（学習用の0.0.0.0/0は危険）

## コスト注意

- NAT Gatewayは時間課金 + データ処理課金があり、学習用途でもコストが目立ちます。
- 不要な場合はNAT関連リソースを削る/コメントアウトして構成を簡略化してください。

## 削除手順

```bash
terraform destroy
```

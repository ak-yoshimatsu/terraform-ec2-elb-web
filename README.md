# Terraform Modules

## ディレクトリ構成

VPC/Subnet/RT/NAT + SG + EIC Endpoint + EC2 + ALB 構成を、3モジュールにまとめる

- `modules/network`：VPC / Subnet / IGW / NAT / RouteTable
- `modules/security`：Security Groups（ALB / Web / EIC）
- `modules/app`：EC2 / EIC Endpoint / ALB / TG / Listener

```txt
.
├── main.tf
├── variables.tf
├── versions.tf
├── outputs.tf
├── README.md
├── terraform.tfvars            # gitignore推奨
├── modules
│   ├── network
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── security
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   └── app
│       ├── main.tf
│       ├── variables.tf
│       └── outputs.tf
└── .gitignore
```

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

## コスト注意

- NAT Gatewayは時間課金 + データ処理課金があり、学習用途でもコストが目立ちます。
- 不要な場合はNAT関連リソースを削る/コメントアウトして構成を簡略化してください。

## 削除手順

```bash
terraform destroy
```

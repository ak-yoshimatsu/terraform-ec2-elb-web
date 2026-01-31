locals {
  # 設計値はルートに集約して、各モジュールへ渡す
  az_a = "${var.aws_region}a"
  az_c = "${var.aws_region}c"

  vpc_cidr = "10.0.0.0/16"

  public_subnets = [
    { name = "${var.project}-subnet-public-01", cidr = "10.0.0.0/20", az = local.az_a },
    { name = "${var.project}-subnet-public-02", cidr = "10.0.16.0/20", az = local.az_c },
  ]

  private_subnets = [
    { name = "${var.project}-subnet-private-01", cidr = "10.0.64.0/20", az = local.az_a },
    { name = "${var.project}-subnet-private-02", cidr = "10.0.80.0/20", az = local.az_c },
  ]

  common_tags = { Project = var.project }
}

module "network" {
  source = "./modules/network"

  project         = var.project
  vpc_name        = "${var.project}-vpc"
  vpc_cidr        = local.vpc_cidr
  public_subnets  = local.public_subnets
  private_subnets = local.private_subnets
  common_tags     = local.common_tags
}

module "security" {
  source = "./modules/security"

  project          = var.project
  vpc_id           = module.network.vpc_id
  ssh_ingress_cidr = var.ssh_ingress_cidr
  common_tags      = local.common_tags
}

module "app" {
  source = "./modules/app"

  project            = var.project
  vpc_id             = module.network.vpc_id
  public_subnet_ids  = module.network.public_subnet_ids
  private_subnet_ids = module.network.private_subnet_ids

  alb_sg_id  = module.security.alb_sg_id
  web_sg_id  = module.security.web_sg_id
  eice_sg_id = module.security.eice_sg_id

  key_name    = var.key_name
  common_tags = local.common_tags
}
variable "aws_region" {
  type    = string
  default = "ap-northeast-1"
}

variable "project" {
  type    = string
  default = "sample"
}

variable "key_name" {
  type        = string
  description = "Existing EC2 key pair name (provided via tfvars, not committed to git)"
}

variable "ssh_ingress_cidr" {
  type        = string
  default     = "0.0.0.0/0"
  description = "Source CIDR allowed to SSH into EC2 Instance Connect Endpoint (tighten in real env)"
}
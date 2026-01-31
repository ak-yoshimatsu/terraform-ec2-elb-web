variable "project" { type = string }
variable "vpc_id" { type = string }

variable "ssh_ingress_cidr" { type = string }

variable "common_tags" {
  type    = map(string)
  default = {}
}
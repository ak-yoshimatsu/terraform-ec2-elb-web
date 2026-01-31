variable "project" { type = string }
variable "vpc_name" { type = string }
variable "vpc_cidr" { type = string }

variable "public_subnets" {
  type = list(object({
    name = string
    cidr = string
    az   = string
  }))
}

variable "private_subnets" {
  type = list(object({
    name = string
    cidr = string
    az   = string
  }))
}

variable "common_tags" {
  type    = map(string)
  default = {}
}
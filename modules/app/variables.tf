variable "project" { type = string }
variable "vpc_id" { type = string }

variable "public_subnet_ids" { type = list(string) }
variable "private_subnet_ids" { type = list(string) }

variable "alb_sg_id" { type = string }
variable "web_sg_id" { type = string }
variable "eice_sg_id" { type = string }

variable "key_name" { type = string }

variable "common_tags" {
  type    = map(string)
  default = {}
}
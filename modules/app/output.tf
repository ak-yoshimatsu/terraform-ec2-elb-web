output "alb_dns_name" {
  value = aws_lb.this.dns_name
}

output "eice_ids" {
  value = { for k, v in aws_ec2_instance_connect_endpoint.this : k => v.id }
}
# ブラウザでアクセスするためのALB DNS名
output "alb_dns_name" {
  value = aws_lb.this.dns_name
}

# EIC Endpoint のID（必要に応じて運用メモや接続手順で参照）
output "eice_ids" {
  value = {
    eice_1a = aws_ec2_instance_connect_endpoint.eice_1a.id
    eice_1c = aws_ec2_instance_connect_endpoint.eice_1c.id
  }
}
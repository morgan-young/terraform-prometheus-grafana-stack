output "instance_state" {
  description = "The state of the ec2 instance "
  value       = module.ec2.instance_state
}

output "instance_public_dns" {
  description = "The Public DNS address of the ec2 instance"
  value       = module.ec2.instance_public_dns
}

output "instance_public_ip" {
  description = "The Public Ip address of the ec2 instance"
  value       = module.ec2.instance_public_ip
}

output "alb_dns_name" {
  description = "DNS name of the ALB when enabled"
  value       = var.create_alb ? aws_lb.app_alb[0].dns_name : null
}

output "app_url" {
  description = "HTTP URL for the app (ALB if enabled, otherwise EC2 public IP + port)"
  value = var.create_alb ? "http://${aws_lb.app_alb[0].dns_name}" : (
    length(module.ec2.instance_public_ip) > 0 ? "http://${module.ec2.instance_public_ip[0]}:${var.alb_target_port}" : null
  )
}


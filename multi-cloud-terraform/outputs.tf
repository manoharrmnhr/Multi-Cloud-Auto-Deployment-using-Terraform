# ============================================================
# outputs.tf — Output Values
# ============================================================

output "aws_instance_id" {
  description = "AWS EC2 Instance ID"
  value       = module.aws_webserver.instance_id
}

output "aws_public_ip" {
  description = "AWS EC2 Public IP"
  value       = module.aws_webserver.public_ip
}

output "aws_nginx_url" {
  description = "AWS NGINX endpoint URL"
  value       = "http://${module.aws_webserver.public_ip}"
}

output "gcp_instance_id" {
  description = "GCP Compute Instance name"
  value       = module.gcp_webserver.instance_id
}

output "gcp_public_ip" {
  description = "GCP Compute Instance Public IP"
  value       = module.gcp_webserver.public_ip
}

output "gcp_nginx_url" {
  description = "GCP NGINX endpoint URL"
  value       = "http://${module.gcp_webserver.public_ip}"
}

output "dnsmasq_config_path" {
  description = "Local DNSMasq configuration file path"
  value       = "${path.module}/dnsmasq/dnsmasq.conf"
}

output "health_check_script_path" {
  description = "Path to generated health-check script"
  value       = "${path.module}/scripts/health_check.sh"
}

output "deployment_summary" {
  description = "Quick deployment summary"
  value = <<-EOT
  ╔══════════════════════════════════════════════════╗
  ║        Multi-Cloud Deployment Summary            ║
  ╠══════════════════════════════════════════════════╣
  ║  AWS  NGINX  → http://${module.aws_webserver.public_ip}
  ║  GCP  NGINX  → http://${module.gcp_webserver.public_ip}
  ║  Local Domain → multicloud.local
  ╚══════════════════════════════════════════════════╝
  EOT
}

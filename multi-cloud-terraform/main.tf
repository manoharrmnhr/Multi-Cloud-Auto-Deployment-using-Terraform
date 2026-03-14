# ============================================================
# Multi-Cloud Auto Deployment — AWS + GCP (Free Tier)
# Author: DevOps Multi-Cloud Project
# Description: Provisions NGINX web servers on AWS & GCP
#              simultaneously with health-check routing via
#              local DNSMasq configuration.
# ============================================================

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.4"
    }
  }
}

# ─────────────────────────────────────────
# Provider: AWS (us-east-1 — Free Tier)
# ─────────────────────────────────────────
provider "aws" {
  region     = var.aws_region
  access_key = var.aws_access_key
  secret_key = var.aws_secret_key
}

# ─────────────────────────────────────────
# Provider: GCP (us-central1 — Free Tier)
# ─────────────────────────────────────────
provider "google" {
  project     = var.gcp_project_id
  region      = var.gcp_region
  credentials = file(var.gcp_credentials_file)
}

# ─────────────────────────────────────────
# MODULE: AWS Web Server
# ─────────────────────────────────────────
module "aws_webserver" {
  source = "./modules/aws_webserver"

  instance_type    = var.aws_instance_type
  ami_id           = var.aws_ami_id
  key_name         = var.aws_key_name
  environment      = var.environment
  project_name     = var.project_name
}

# ─────────────────────────────────────────
# MODULE: GCP Web Server
# ─────────────────────────────────────────
module "gcp_webserver" {
  source = "./modules/gcp_webserver"

  machine_type     = var.gcp_machine_type
  zone             = var.gcp_zone
  project_id       = var.gcp_project_id
  environment      = var.environment
  project_name     = var.project_name
}

# ─────────────────────────────────────────
# LOCAL: DNSMasq config for routing
# ─────────────────────────────────────────
resource "local_file" "dnsmasq_config" {
  filename = "${path.module}/dnsmasq/dnsmasq.conf"
  content  = templatefile("${path.module}/templates/dnsmasq.conf.tpl", {
    aws_ip  = module.aws_webserver.public_ip
    gcp_ip  = module.gcp_webserver.public_ip
    domain  = var.local_domain
  })
}

# ─────────────────────────────────────────
# LOCAL: Health-check script
# ─────────────────────────────────────────
resource "local_file" "health_check_script" {
  filename        = "${path.module}/scripts/health_check.sh"
  file_permission = "0755"
  content         = templatefile("${path.module}/templates/health_check.sh.tpl", {
    aws_ip  = module.aws_webserver.public_ip
    gcp_ip  = module.gcp_webserver.public_ip
    domain  = var.local_domain
  })
}

# ============================================================
# variables.tf — Input Variables
# ============================================================

# ── General ──────────────────────────────
variable "project_name" {
  description = "Name prefix for all resources"
  type        = string
  default     = "multi-cloud-demo"
}

variable "environment" {
  description = "Deployment environment (dev / staging / prod)"
  type        = string
  default     = "dev"
}

variable "local_domain" {
  description = "Local domain used by DNSMasq for simulated routing"
  type        = string
  default     = "multicloud.local"
}

# ── AWS ──────────────────────────────────
variable "aws_region" {
  description = "AWS region (Free Tier: us-east-1)"
  type        = string
  default     = "us-east-1"
}

variable "aws_access_key" {
  description = "AWS Access Key ID"
  type        = string
  sensitive   = true
}

variable "aws_secret_key" {
  description = "AWS Secret Access Key"
  type        = string
  sensitive   = true
}

variable "aws_instance_type" {
  description = "EC2 instance type (Free Tier eligible)"
  type        = string
  default     = "t2.micro"
}

variable "aws_ami_id" {
  description = "Amazon Machine Image ID (Ubuntu 22.04 LTS us-east-1)"
  type        = string
  default     = "ami-0c7217cdde317cfec"   # Ubuntu 22.04 LTS — us-east-1
}

variable "aws_key_name" {
  description = "Name of the existing EC2 Key Pair for SSH access"
  type        = string
}

# ── GCP ──────────────────────────────────
variable "gcp_project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "gcp_region" {
  description = "GCP region (Free Tier: us-central1)"
  type        = string
  default     = "us-central1"
}

variable "gcp_zone" {
  description = "GCP zone"
  type        = string
  default     = "us-central1-a"
}

variable "gcp_machine_type" {
  description = "GCP machine type (Free Tier: e2-micro)"
  type        = string
  default     = "e2-micro"
}

variable "gcp_credentials_file" {
  description = "Path to GCP service-account JSON credentials file"
  type        = string
  default     = "~/.gcp/credentials.json"
}

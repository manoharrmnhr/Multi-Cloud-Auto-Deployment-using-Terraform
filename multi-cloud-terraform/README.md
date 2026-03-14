# ☁️ Multi-Cloud Auto Deployment using Terraform (AWS + GCP)

[![Terraform](https://img.shields.io/badge/Terraform-≥1.5-7B42BC?logo=terraform)](https://www.terraform.io/)
[![AWS Free Tier](https://img.shields.io/badge/AWS-Free%20Tier-FF9900?logo=amazonaws)](https://aws.amazon.com/free/)
[![GCP Free Tier](https://img.shields.io/badge/GCP-Free%20Tier-4285F4?logo=googlecloud)](https://cloud.google.com/free)
[![NGINX](https://img.shields.io/badge/NGINX-Web%20Server-009639?logo=nginx)](https://nginx.org/)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

> **Provision NGINX web servers on AWS (EC2) and GCP (Compute Engine) simultaneously with a single `terraform apply` command, with local DNS routing via DNSMasq.**

---

## 📋 Table of Contents

- [Overview](#overview)
- [Architecture Diagram](#architecture-diagram)
- [Prerequisites](#prerequisites)
- [Project Structure](#project-structure)
- [Step-by-Step Setup Guide](#step-by-step-setup-guide)
  - [1. Install Required Tools](#1-install-required-tools)
  - [2. Configure AWS Credentials](#2-configure-aws-credentials)
  - [3. Configure GCP Credentials](#3-configure-gcp-credentials)
  - [4. Clone & Configure the Project](#4-clone--configure-the-project)
  - [5. Initialize Terraform](#5-initialize-terraform)
  - [6. Plan the Deployment](#6-plan-the-deployment)
  - [7. Deploy to Both Clouds](#7-deploy-to-both-clouds)
  - [8. Configure DNSMasq Locally](#8-configure-dnsmasq-locally)
  - [9. Run Health Checks](#9-run-health-checks)
  - [10. Validate in Cloud Dashboards](#10-validate-in-cloud-dashboards)
  - [11. Destroy Infrastructure](#11-destroy-infrastructure)
- [Free Tier Reference](#free-tier-reference)
- [Troubleshooting](#troubleshooting)
- [Contributing](#contributing)

---

## Overview

This project demonstrates **Infrastructure as Code (IaC)** using Terraform to provision and manage resources across two major cloud providers simultaneously:

| Cloud | Service | Instance | Region |
|-------|---------|----------|--------|
| **AWS** | EC2 + Elastic IP | t2.micro (Free Tier) | us-east-1 |
| **GCP** | Compute Engine + Static IP | e2-micro (Free Tier) | us-central1 |

Each cloud instance runs **NGINX** as a web server and exposes:
- `/` — branded landing page identifying the cloud provider
- `/health/index.json` — JSON health-check endpoint

**DNSMasq** runs locally to simulate DNS-based multi-cloud routing, resolving `multicloud.local` to the active/primary cloud endpoint.

---

## Architecture Diagram

```
┌─────────────────────────────────────────────────────────────────┐
│                    Developer Machine                             │
│                                                                  │
│  ┌──────────────┐    terraform apply    ┌─────────────────────┐ │
│  │  Terraform   │──────────────────────►│   Terraform State   │ │
│  │  CLI         │                       │   (local .tfstate)  │ │
│  └──────┬───────┘                       └─────────────────────┘ │
│         │                                                        │
│  ┌──────▼───────┐                                               │
│  │  DNSMasq     │  multicloud.local → AWS/GCP IP               │
│  │  (port 5353) │                                               │
│  └──────────────┘                                               │
└─────────────────────────────┬───────────────────────────────────┘
                               │ Internet
          ┌────────────────────┼─────────────────────┐
          │                    │                      │
          ▼                    │                      ▼
┌─────────────────┐            │          ┌─────────────────────┐
│   AWS (us-east-1│            │          │  GCP (us-central1)  │
│                 │            │          │                     │
│  ┌───────────┐  │            │          │  ┌───────────────┐  │
│  │    VPC    │  │            │          │  │  VPC Network  │  │
│  │ 10.0.0/16 │  │            │          │  │  10.1.0.0/16  │  │
│  └─────┬─────┘  │            │          │  └──────┬────────┘  │
│        │        │            │          │         │           │
│  ┌─────▼─────┐  │            │          │  ┌──────▼────────┐  │
│  │  Public   │  │            │          │  │    Subnet     │  │
│  │  Subnet   │  │            │          │  │  10.1.0.0/24  │  │
│  └─────┬─────┘  │            │          │  └──────┬────────┘  │
│        │        │            │          │         │           │
│  ┌─────▼─────┐  │            │          │  ┌──────▼────────┐  │
│  │  EC2 t2.  │  │◄HTTP:80   │  HTTP:80►│  │ GCE e2-micro  │  │
│  │  micro    │  │            │          │  │               │  │
│  │  NGINX    │  │            │          │  │   NGINX       │  │
│  └─────┬─────┘  │            │          │  └──────┬────────┘  │
│        │        │            │          │         │           │
│  ┌─────▼─────┐  │            │          │  ┌──────▼────────┐  │
│  │ Elastic   │  │            │          │  │  Static IP    │  │
│  │    IP     │  │            │          │  │               │  │
│  └───────────┘  │            │          │  └───────────────┘  │
│                 │            │          │                     │
│  Security Group │            │          │  Firewall Rules     │
│  Port 80/443/22 │            │          │  Port 80/443/22     │
└─────────────────┘            │          └─────────────────────┘
                               │
                    Health Check Flow:
                    scripts/health_check.sh
                    → curl AWS /health/index.json
                    → curl GCP /health/index.json
                    → dig @127.0.0.1:5353 DNS
```

---

## Prerequisites

| Tool | Version | Purpose |
|------|---------|---------|
| [Terraform](https://developer.hashicorp.com/terraform/downloads) | ≥ 1.5.0 | IaC provisioning |
| [AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/install-cliv2.html) | ≥ 2.x | AWS authentication |
| [gcloud CLI](https://cloud.google.com/sdk/docs/install) | Latest | GCP authentication |
| [DNSMasq](https://thekelleys.org.uk/dnsmasq/doc.html) | Any | Local DNS routing |
| curl | Any | Health checks |
| dig (dnsutils) | Any | DNS validation |
| Git | Any | Clone repo |

**Accounts Required:**
- AWS account with Free Tier active
- GCP account with Free Tier / billing enabled and a project created
- An **EC2 Key Pair** created in `us-east-1`
- A **GCP Service Account** with `Compute Admin` role and a downloaded JSON key

---

## Project Structure

```
multi-cloud-terraform/
├── main.tf                          # Root: providers, modules, local files
├── variables.tf                     # All input variables
├── outputs.tf                       # Output values (IPs, URLs, summary)
├── terraform.tfvars.example         # Template — copy to terraform.tfvars
├── .gitignore                       # Excludes secrets & state files
│
├── modules/
│   ├── aws_webserver/
│   │   ├── main.tf                  # VPC, IGW, Subnet, SG, EC2, EIP
│   │   ├── variables.tf
│   │   └── outputs.tf
│   └── gcp_webserver/
│       ├── main.tf                  # VPC Network, Firewall, GCE, Static IP
│       ├── variables.tf
│       └── outputs.tf
│
├── templates/
│   ├── dnsmasq.conf.tpl             # DNSMasq config template
│   └── health_check.sh.tpl         # Health check script template
│
├── dnsmasq/
│   └── dnsmasq.conf                # Auto-generated after terraform apply
│
└── scripts/
    └── health_check.sh             # Auto-generated after terraform apply
```

---

## Step-by-Step Setup Guide

### 1. Install Required Tools

#### macOS (Homebrew)
```bash
brew tap hashicorp/tap
brew install hashicorp/tap/terraform awscli google-cloud-sdk dnsmasq bind curl
```

#### Ubuntu / Debian
```bash
# Terraform
wget -O - https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor \
  -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] \
  https://apt.releases.hashicorp.com $(lsb_release -cs) main" \
  | sudo tee /etc/apt/sources.list.d/hashicorp.list
sudo apt update && sudo apt install -y terraform

# AWS CLI
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip && sudo ./aws/install

# gcloud CLI
curl https://sdk.cloud.google.com | bash && exec -l $SHELL
gcloud init

# DNSMasq & utilities
sudo apt install -y dnsmasq dnsutils curl
```

#### Verify installations
```bash
terraform version    # >= 1.5.0
aws --version        # >= 2.x
gcloud version
dnsmasq --version
```

---

### 2. Configure AWS Credentials

#### 2a. Create IAM User (AWS Console)
1. Go to **IAM** → **Users** → **Create user**
2. Name: `terraform-deployer`
3. Attach policies: `AmazonEC2FullAccess`, `AmazonVPCFullAccess`
4. Create user → **Security credentials** → **Create access key**
5. Download CSV with `Access Key ID` and `Secret Access Key`

#### 2b. Create EC2 Key Pair
1. Go to **EC2** → **Key Pairs** → **Create key pair**
2. Name: `multi-cloud-key`, Type: RSA, Format: `.pem`
3. Download and secure the `.pem` file:
```bash
mv ~/Downloads/multi-cloud-key.pem ~/.ssh/
chmod 400 ~/.ssh/multi-cloud-key.pem
```

#### 2c. Configure AWS CLI
```bash
aws configure
# AWS Access Key ID: <your-access-key-id>
# AWS Secret Access Key: <your-secret-key>
# Default region: us-east-1
# Default output format: json
```

---

### 3. Configure GCP Credentials

#### 3a. Create a GCP Project
```bash
# List existing projects
gcloud projects list

# Create new project (optional)
gcloud projects create multi-cloud-demo-$(date +%s) --name="Multi-Cloud Demo"

# Set active project
gcloud config set project YOUR_PROJECT_ID
```

#### 3b. Enable Required APIs
```bash
gcloud services enable compute.googleapis.com
gcloud services enable iam.googleapis.com
```

#### 3c. Create Service Account & Download Key
```bash
# Create service account
gcloud iam service-accounts create terraform-sa \
  --display-name="Terraform Service Account"

# Grant Compute Admin role
gcloud projects add-iam-policy-binding YOUR_PROJECT_ID \
  --member="serviceAccount:terraform-sa@YOUR_PROJECT_ID.iam.gserviceaccount.com" \
  --role="roles/compute.admin"

# Download JSON key
mkdir -p ~/.gcp
gcloud iam service-accounts keys create ~/.gcp/credentials.json \
  --iam-account="terraform-sa@YOUR_PROJECT_ID.iam.gserviceaccount.com"

chmod 600 ~/.gcp/credentials.json
```

---

### 4. Clone & Configure the Project

```bash
# Clone the repository
git clone https://github.com/YOUR_USERNAME/multi-cloud-terraform.git
cd multi-cloud-terraform

# Copy and edit the variables file
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` with your actual values:
```hcl
# terraform.tfvars (NEVER commit this file!)
project_name = "multi-cloud-demo"
environment  = "dev"
local_domain = "multicloud.local"

# AWS
aws_access_key    = "AKIAIOSFODNN7EXAMPLE"
aws_secret_key    = "wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY"
aws_region        = "us-east-1"
aws_instance_type = "t2.micro"
aws_ami_id        = "ami-0c7217cdde317cfec"
aws_key_name      = "multi-cloud-key"

# GCP
gcp_project_id       = "my-project-123456"
gcp_region           = "us-central1"
gcp_zone             = "us-central1-a"
gcp_machine_type     = "e2-micro"
gcp_credentials_file = "~/.gcp/credentials.json"
```

---

### 5. Initialize Terraform

```bash
terraform init
```

**Expected output:**
```
Initializing the backend...
Initializing modules...
- aws_webserver in modules/aws_webserver
- gcp_webserver in modules/gcp_webserver

Initializing provider plugins...
- Finding hashicorp/aws versions matching "~> 5.0"...
- Finding hashicorp/google versions matching "~> 5.0"...
- Installing hashicorp/aws v5.x.x...
- Installing hashicorp/google v5.x.x...

Terraform has been successfully initialized!
```

---

### 6. Plan the Deployment

```bash
terraform plan -out=tfplan
```

Review the plan. You should see approximately **15–18 resources** to be created:
- AWS: VPC, Internet Gateway, Subnet, Route Table, Route Table Association, Security Group, EC2 Instance, Elastic IP
- GCP: VPC Network, Subnet, 2× Firewall Rules, Static IP, Compute Instance
- Local: DNSMasq config file, health check script

```bash
# Check resource count
terraform plan | grep "Plan:"
# Plan: 15 to add, 0 to change, 0 to destroy.
```

---

### 7. Deploy to Both Clouds

```bash
# Apply with the saved plan (no interactive prompt)
terraform apply tfplan

# OR apply interactively
terraform apply
# Type: yes
```

**Expected deployment time:** 3–5 minutes

**Sample output after apply:**
```
Apply complete! Resources: 15 added, 0 changed, 0 destroyed.

Outputs:

aws_public_ip     = "54.123.45.67"
aws_nginx_url     = "http://54.123.45.67"
gcp_public_ip     = "34.72.89.101"
gcp_nginx_url     = "http://34.72.89.101"
deployment_summary = <<EOT
╔══════════════════════════════════════════════════╗
║        Multi-Cloud Deployment Summary            ║
╠══════════════════════════════════════════════════╣
║  AWS  NGINX  → http://54.123.45.67
║  GCP  NGINX  → http://34.72.89.101
║  Local Domain → multicloud.local
╚══════════════════════════════════════════════════╝
EOT
```

> ⏳ **Note:** Allow 60–90 seconds after apply for NGINX to finish installing via user-data scripts.

---

### 8. Configure DNSMasq Locally

Terraform automatically generates `dnsmasq/dnsmasq.conf`. Copy it to DNSMasq's config directory:

#### macOS
```bash
# Copy generated config
sudo cp dnsmasq/dnsmasq.conf /usr/local/etc/dnsmasq.conf

# Restart DNSMasq
sudo brew services restart dnsmasq

# Configure macOS to use local DNS for .local domain
sudo mkdir -p /etc/resolver
echo "nameserver 127.0.0.1" | sudo tee /etc/resolver/local
echo "port 5353" | sudo tee -a /etc/resolver/local
```

#### Ubuntu / Debian
```bash
# Disable systemd-resolved conflict on port 53
sudo systemctl stop systemd-resolved
sudo systemctl disable systemd-resolved

# Copy generated config
sudo cp dnsmasq/dnsmasq.conf /etc/dnsmasq.conf

# Restart DNSMasq
sudo systemctl enable dnsmasq
sudo systemctl restart dnsmasq

# Add to /etc/resolv.conf
echo "nameserver 127.0.0.1" | sudo tee /etc/resolv.conf
```

#### Verify DNS resolution
```bash
dig +short @127.0.0.1 -p 5353 multicloud.local
# → Should return AWS public IP

dig +short @127.0.0.1 -p 5353 aws.multicloud.local
dig +short @127.0.0.1 -p 5353 gcp.multicloud.local
```

---

### 9. Run Health Checks

```bash
# Make executable and run
chmod +x scripts/health_check.sh
./scripts/health_check.sh
```

**Expected output:**
```
╔══════════════════════════════════════════════════╗
║   Multi-Cloud Health Check — AWS + GCP           ║
╚══════════════════════════════════════════════════╝

[AWS — us-east-1]
  [PASS] AWS NGINX Home Page    → HTTP 200
  [PASS] AWS Health Endpoint    → HTTP 200

[GCP — us-central1]
  [PASS] GCP NGINX Home Page    → HTTP 200
  [PASS] GCP Health Endpoint    → HTTP 200

[DNS Resolution — DNSMasq]
  aws.multicloud.local → 54.123.45.67
  gcp.multicloud.local → 34.72.89.101

══════════════════════════════════════════════════
  Results:  4 passed  |  0 failed
══════════════════════════════════════════════════
```

**Manual curl checks:**
```bash
# Get Terraform outputs
AWS_IP=$(terraform output -raw aws_public_ip)
GCP_IP=$(terraform output -raw gcp_public_ip)

# Test AWS endpoint
curl -s http://$AWS_IP/health/index.json | python3 -m json.tool

# Test GCP endpoint
curl -s http://$GCP_IP/health/index.json | python3 -m json.tool

# Expected JSON response:
# {
#   "status": "healthy",
#   "cloud": "aws",          ← or "gcp"
#   "timestamp": "2024-01-15T12:34:56Z"
# }
```

---

### 10. Validate in Cloud Dashboards

#### AWS Console Validation
1. Log in to [AWS Console](https://console.aws.amazon.com)
2. **EC2 Dashboard** → **Instances** → Find `multi-cloud-demo-aws-web`
   - State: ✅ Running
   - Instance type: t2.micro
   - Public IPv4: matches Terraform output
3. **VPC Dashboard** → Verify VPC `multi-cloud-demo-vpc` created
4. **EC2 → Security Groups** → Verify ports 80, 443, 22 open
5. Visit `http://<AWS_IP>` in browser → Orange AWS landing page

#### GCP Console Validation
1. Log in to [GCP Console](https://console.cloud.google.com)
2. **Compute Engine** → **VM Instances** → Find `multi-cloud-demo-gcp-web`
   - Status: ✅ Running
   - Machine type: e2-micro
   - External IP: matches Terraform output
3. **VPC Network** → Verify `multi-cloud-demo-vpc` created
4. **Firewall** → Verify HTTP and SSH rules exist
5. Visit `http://<GCP_IP>` in browser → Blue GCP landing page

---

### 11. Destroy Infrastructure

> ⚠️ **Important:** Always destroy resources when not in use to avoid unexpected charges!

```bash
# Preview what will be destroyed
terraform plan -destroy

# Destroy all resources
terraform destroy
# Type: yes

# Verify destruction
aws ec2 describe-instances --filters "Name=tag:Project,Values=multi-cloud-demo" \
  --query 'Reservations[].Instances[].State.Name'
# → []

gcloud compute instances list --filter="name:multi-cloud-demo"
# → (empty)
```

---

## Free Tier Reference

### AWS Free Tier (12 months)
| Resource | Free Tier Limit | This Project Uses |
|----------|----------------|-------------------|
| EC2 t2.micro | 750 hrs/month | 1 instance |
| EBS Storage | 30 GB | 8 GB (root) |
| Elastic IP | Free when attached | 1 EIP |
| Data Transfer | 1 GB/month outbound | Minimal |

### GCP Free Tier (Always Free)
| Resource | Free Tier Limit | This Project Uses |
|----------|----------------|-------------------|
| e2-micro | 1 instance in us-central1 | 1 instance |
| Standard Storage | 30 GB | 10 GB (boot disk) |
| Static IP | Free when in use | 1 static IP |
| Egress | 1 GB/month (external) | Minimal |

---

## Troubleshooting

### NGINX not responding after deploy
```bash
# SSH into AWS instance
ssh -i ~/.ssh/multi-cloud-key.pem ubuntu@<AWS_IP>
sudo systemctl status nginx
sudo cat /var/log/cloud-init-output.log

# SSH into GCP instance
gcloud compute ssh multi-cloud-demo-gcp-web --zone=us-central1-a
sudo systemctl status nginx
sudo journalctl -u google-startup-scripts
```

### Terraform AWS authentication error
```bash
# Re-verify credentials
aws sts get-caller-identity
# Re-configure if needed
aws configure
```

### Terraform GCP authentication error
```bash
# Test credentials file
gcloud auth application-default login
# Or verify service account key path in terraform.tfvars
```

### DNSMasq not resolving
```bash
# Check if DNSMasq is running
sudo systemctl status dnsmasq

# Check port conflict
sudo lsof -i :5353
sudo lsof -i :53

# Restart
sudo systemctl restart dnsmasq
```

### Terraform state lock error
```bash
# Force unlock (use with caution)
terraform force-unlock <LOCK_ID>
```

---

## Contributing

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/add-azure-provider`
3. Commit changes: `git commit -m 'feat: add Azure provider module'`
4. Push to the branch: `git push origin feature/add-azure-provider`
5. Open a Pull Request

---

## License

MIT License — see [LICENSE](LICENSE) file for details.

---

<div align="center">
  <strong>Built with ❤️ using Terraform, AWS, and GCP Free Tier</strong><br>
  <em>Single command. Two clouds. Zero cost.</em>
</div>

# ============================================================
# modules/aws_webserver/main.tf
# Provisions: VPC, Subnet, IGW, Security Group, EC2 + NGINX
# ============================================================

# ── VPC ──────────────────────────────────
resource "aws_vpc" "main" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name        = "${var.project_name}-vpc"
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}

# ── Internet Gateway ─────────────────────
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-igw"
  }
}

# ── Public Subnet ─────────────────────────
resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.1.0/24"
  map_public_ip_on_launch = true
  availability_zone       = "${var.aws_region}a"

  tags = {
    Name = "${var.project_name}-public-subnet"
  }
}

# ── Route Table ───────────────────────────
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = {
    Name = "${var.project_name}-rt"
  }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

# ── Security Group ────────────────────────
resource "aws_security_group" "web_sg" {
  name        = "${var.project_name}-web-sg"
  description = "Allow HTTP, HTTPS, and SSH"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HTTPS"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]   # Restrict in production!
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-web-sg"
  }
}

# ── EC2 Instance with NGINX ───────────────
resource "aws_instance" "web" {
  ami                    = var.ami_id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.web_sg.id]
  key_name               = var.key_name

  # NGINX user-data bootstrap
  user_data = <<-EOF
    #!/bin/bash
    set -euo pipefail
    apt-get update -y
    apt-get install -y nginx curl

    # Custom index page
    cat > /var/www/html/index.html <<HTML
    <!DOCTYPE html>
    <html lang="en">
    <head><meta charset="UTF-8"><title>AWS - Multi-Cloud Demo</title>
    <style>
      body{font-family:Arial,sans-serif;background:#FF9900;display:flex;
           justify-content:center;align-items:center;height:100vh;margin:0;}
      .card{background:#fff;padding:40px;border-radius:12px;text-align:center;
            box-shadow:0 8px 24px rgba(0,0,0,.2);}
      h1{color:#232F3E;}span{color:#FF9900;font-weight:bold;}
    </style></head>
    <body>
      <div class="card">
        <h1>☁️ Running on <span>AWS</span></h1>
        <p>Instance: $(curl -s http://169.254.169.254/latest/meta-data/instance-id)</p>
        <p>Region: us-east-1</p>
        <p>Status: <strong>HEALTHY ✅</strong></p>
      </div>
    </body></html>
HTML

    # Health check endpoint
    mkdir -p /var/www/html/health
    echo '{"status":"healthy","cloud":"aws","timestamp":"'$(date -u +%Y-%m-%dT%H:%M:%SZ)'"}' \
      > /var/www/html/health/index.json

    systemctl enable nginx
    systemctl restart nginx
  EOF

  tags = {
    Name        = "${var.project_name}-aws-web"
    Environment = var.environment
    Cloud       = "AWS"
    ManagedBy   = "Terraform"
  }
}

# ── Elastic IP ────────────────────────────
resource "aws_eip" "web_eip" {
  instance = aws_instance.web.id
  domain   = "vpc"

  tags = {
    Name = "${var.project_name}-eip"
  }
}

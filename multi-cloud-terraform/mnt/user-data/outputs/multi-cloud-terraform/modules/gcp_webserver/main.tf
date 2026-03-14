# ============================================================
# modules/gcp_webserver/main.tf
# Provisions: VPC Network, Firewall Rules, GCE Instance + NGINX
# ============================================================

# ── VPC Network ──────────────────────────
resource "google_compute_network" "vpc" {
  name                    = "${var.project_name}-vpc"
  auto_create_subnetworks = false
}

# ── Subnet ───────────────────────────────
resource "google_compute_subnetwork" "public" {
  name          = "${var.project_name}-subnet"
  ip_cidr_range = "10.1.0.0/24"
  region        = var.gcp_region
  network       = google_compute_network.vpc.id
}

# ── Firewall: Allow HTTP ──────────────────
resource "google_compute_firewall" "allow_http" {
  name    = "${var.project_name}-allow-http"
  network = google_compute_network.vpc.name

  allow {
    protocol = "tcp"
    ports    = ["80", "443"]
  }

  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["web-server"]
}

# ── Firewall: Allow SSH ───────────────────
resource "google_compute_firewall" "allow_ssh" {
  name    = "${var.project_name}-allow-ssh"
  network = google_compute_network.vpc.name

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  source_ranges = ["0.0.0.0/0"]   # Restrict in production!
  target_tags   = ["web-server"]
}

# ── Static External IP ────────────────────
resource "google_compute_address" "web_ip" {
  name   = "${var.project_name}-web-ip"
  region = var.gcp_region
}

# ── GCE Instance with NGINX ───────────────
resource "google_compute_instance" "web" {
  name         = "${var.project_name}-gcp-web"
  machine_type = var.machine_type
  zone         = var.zone

  tags = ["web-server"]

  boot_disk {
    initialize_params {
      image = "ubuntu-os-cloud/ubuntu-2204-lts"
      size  = 10   # GB — Free Tier includes 30 GB total
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.public.id

    access_config {
      nat_ip = google_compute_address.web_ip.address
    }
  }

  # NGINX user-data bootstrap
  metadata_startup_script = <<-EOF
    #!/bin/bash
    set -euo pipefail
    apt-get update -y
    apt-get install -y nginx curl

    INSTANCE_NAME=$(curl -s -H "Metadata-Flavor: Google" \
      http://metadata.google.internal/computeMetadata/v1/instance/name)
    ZONE=$(curl -s -H "Metadata-Flavor: Google" \
      http://metadata.google.internal/computeMetadata/v1/instance/zone | awk -F/ '{print $NF}')

    cat > /var/www/html/index.html <<HTML
    <!DOCTYPE html>
    <html lang="en">
    <head><meta charset="UTF-8"><title>GCP - Multi-Cloud Demo</title>
    <style>
      body{font-family:Arial,sans-serif;background:#4285F4;display:flex;
           justify-content:center;align-items:center;height:100vh;margin:0;}
      .card{background:#fff;padding:40px;border-radius:12px;text-align:center;
            box-shadow:0 8px 24px rgba(0,0,0,.2);}
      h1{color:#1A73E8;}span{color:#4285F4;font-weight:bold;}
    </style></head>
    <body>
      <div class="card">
        <h1>☁️ Running on <span>GCP</span></h1>
        <p>Instance: $INSTANCE_NAME</p>
        <p>Zone: $ZONE</p>
        <p>Status: <strong>HEALTHY ✅</strong></p>
      </div>
    </body></html>
HTML

    mkdir -p /var/www/html/health
    echo '{"status":"healthy","cloud":"gcp","timestamp":"'$(date -u +%Y-%m-%dT%H:%M:%SZ)'"}' \
      > /var/www/html/health/index.json

    systemctl enable nginx
    systemctl restart nginx
  EOF

  labels = {
    environment = var.environment
    managed-by  = "terraform"
    cloud       = "gcp"
  }
}

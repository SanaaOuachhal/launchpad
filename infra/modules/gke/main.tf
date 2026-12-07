resource "google_compute_network" "this" {
  name                    = "${var.cluster_name}-vpc"
  project                 = var.project_id
  auto_create_subnetworks = false
  description             = "LaunchPad VPC. Skeleton only: do not apply until the project, billing, and state bucket are ready."
}

resource "google_compute_subnetwork" "nodes" {
  name                     = "${var.cluster_name}-nodes"
  project                  = var.project_id
  region                   = var.region
  network                  = google_compute_network.this.id
  ip_cidr_range            = var.subnet_cidr
  private_ip_google_access = true
  description              = "Node subnet with secondary ranges for pods and services."

  secondary_ip_range {
    range_name    = "pods"
    ip_cidr_range = var.pods_cidr
  }

  secondary_ip_range {
    range_name    = "services"
    ip_cidr_range = var.services_cidr
  }
}

resource "google_container_cluster" "this" {
  name                = var.cluster_name
  project             = var.project_id
  location            = var.region
  description         = "LaunchPad regional GKE cluster. Review cost and IAM before the first apply."
  deletion_protection = var.deletion_protection

  # Provider 8+ no longer wants remove_default_node_pool. A count of 0 skips
  # the default pool; nodes come from google_container_node_pool.primary.
  initial_node_count = 0

  network    = google_compute_network.this.name
  subnetwork = google_compute_subnetwork.nodes.name

  ip_allocation_policy {
    cluster_secondary_range_name  = "pods"
    services_secondary_range_name = "services"
  }

  workload_identity_config {
    workload_pool = "${var.project_id}.svc.id.goog"
  }

  release_channel {
    channel = var.release_channel
  }
}

resource "google_container_node_pool" "primary" {
  name           = "primary"
  project        = var.project_id
  location       = var.region
  cluster        = google_container_cluster.this.name
  node_count     = var.node_count
  node_locations = length(var.node_locations) == 0 ? null : var.node_locations

  management {
    auto_repair  = true
    auto_upgrade = true
  }

  node_config {
    machine_type = var.machine_type
    disk_size_gb = var.disk_size_gb
    disk_type    = "pd-balanced"
    image_type   = "COS_CONTAINERD"
    spot         = var.spot

    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform",
    ]

    labels = var.labels

    metadata = {
      disable-legacy-endpoints = "true"
    }

    workload_metadata_config {
      mode = "GKE_METADATA"
    }

    shielded_instance_config {
      enable_secure_boot          = true
      enable_integrity_monitoring = true
    }
  }
}

resource "google_service_account" "catalog" {
  account_id   = var.catalog_service_account_id
  project      = var.project_id
  display_name = "LaunchPad catalog workload"
  description  = "Identity assumed by the catalog ServiceAccount through Workload Identity."
}

resource "google_service_account_iam_member" "catalog_workload_identity" {
  service_account_id = google_service_account.catalog.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "serviceAccount:${var.project_id}.svc.id.goog[${var.catalog_namespace}/${var.catalog_kubernetes_service_account}]"
}

output "cluster_name" {
  description = "GKE cluster name."
  value       = google_container_cluster.this.name
}

output "cluster_location" {
  description = "Region of the GKE cluster."
  value       = google_container_cluster.this.location
}

output "cluster_endpoint" {
  description = "Kubernetes API endpoint. Sensitive because it identifies the control plane."
  value       = google_container_cluster.this.endpoint
  sensitive   = true
}

output "cluster_ca_certificate" {
  description = "Base64-encoded cluster CA certificate."
  value       = google_container_cluster.this.master_auth[0].cluster_ca_certificate
  sensitive   = true
}

output "network_name" {
  description = "VPC name."
  value       = google_compute_network.this.name
}

output "subnet_name" {
  description = "Node subnet name."
  value       = google_compute_subnetwork.nodes.name
}

output "catalog_service_account_email" {
  description = "Email to place on the catalog ServiceAccount annotation iam.gke.io/gcp-service-account."
  value       = google_service_account.catalog.email
}

output "workload_pool" {
  description = "Workload Identity pool bound to this project."
  value       = "${var.project_id}.svc.id.goog"
}

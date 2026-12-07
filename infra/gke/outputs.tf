output "cluster_name" {
  description = "GKE cluster name."
  value       = module.gke.cluster_name
}

output "cluster_location" {
  description = "Region of the GKE cluster."
  value       = module.gke.cluster_location
}

output "cluster_endpoint" {
  description = "Kubernetes API endpoint."
  value       = module.gke.cluster_endpoint
  sensitive   = true
}

output "cluster_ca_certificate" {
  description = "Base64-encoded cluster CA certificate."
  value       = module.gke.cluster_ca_certificate
  sensitive   = true
}

output "catalog_service_account_email" {
  description = "Google service account email for the catalog Workload Identity binding."
  value       = module.gke.catalog_service_account_email
}

output "network_name" {
  description = "VPC name."
  value       = module.gke.network_name
}

output "subnet_name" {
  description = "Node subnet name."
  value       = module.gke.subnet_name
}

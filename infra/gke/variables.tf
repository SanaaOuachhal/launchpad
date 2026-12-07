variable "project_id" {
  type        = string
  description = "GCP project that owns the network, cluster, and Workload Identity pool."

  validation {
    condition     = length(var.project_id) > 0
    error_message = "project_id must not be empty."
  }
}

variable "region" {
  type        = string
  description = "Region for the regional GKE cluster and node subnet."
  default     = "europe-west1"
}

variable "cluster_name" {
  type        = string
  description = "GKE cluster name."
  default     = "launchpad"
}

variable "node_count" {
  type        = number
  description = "Nodes per selected zone in the primary pool."
  default     = 1
}

variable "node_locations" {
  type        = list(string)
  description = "Zones for the primary node pool. A lab should set one zone. Empty uses every zone in the region."
  default     = []
}

variable "machine_type" {
  type        = string
  description = "Machine type for the primary node pool."
  default     = "e2-standard-2"
}

variable "deletion_protection" {
  type        = bool
  description = "When true, Terraform cannot destroy the cluster."
  default     = false
}

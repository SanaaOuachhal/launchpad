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
  description = "Region for the regional GKE cluster and node subnet. europe-west1 is the default because it is a common region for a Casablanca-based team."
  default     = "europe-west1"
}

variable "cluster_name" {
  type        = string
  description = "GKE cluster name. Also used as the prefix for the VPC and the catalog service account."
  default     = "launchpad"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{0,38}[a-z0-9]$", var.cluster_name))
    error_message = "cluster_name must be 2-40 characters, lowercase, starting with a letter."
  }
}

variable "node_count" {
  type        = number
  description = "Nodes per zone in the primary pool. A regional cluster multiplies this by the number of zones."
  default     = 1

  validation {
    condition     = var.node_count >= 1 && var.node_count <= 10
    error_message = "node_count must be between 1 and 10."
  }
}

variable "node_locations" {
  type        = list(string)
  description = "Zones for the primary node pool. Leave empty to use every zone in the region. A lab should set a single zone."
  default     = []
}

variable "machine_type" {
  type        = string
  description = "Machine type for the primary node pool."
  default     = "e2-standard-2"
}

variable "disk_size_gb" {
  type        = number
  description = "Boot disk size in GB for each primary node."
  default     = 50
}

variable "spot" {
  type        = bool
  description = "Use Spot VMs for the primary pool. Cheaper for labs, not for a production control plane."
  default     = false
}

variable "deletion_protection" {
  type        = bool
  description = "When true, Terraform cannot destroy the cluster. Keep false only for a lab skeleton."
  default     = false
}

variable "release_channel" {
  type        = string
  description = "GKE release channel."
  default     = "REGULAR"

  validation {
    condition     = contains(["RAPID", "REGULAR", "STABLE", "UNSPECIFIED"], var.release_channel)
    error_message = "release_channel must be RAPID, REGULAR, STABLE, or UNSPECIFIED."
  }
}

variable "subnet_cidr" {
  type        = string
  description = "Primary CIDR for node IPs."
  default     = "10.20.0.0/20"
}

variable "pods_cidr" {
  type        = string
  description = "Secondary CIDR for pod IPs."
  default     = "10.40.0.0/14"
}

variable "services_cidr" {
  type        = string
  description = "Secondary CIDR for ClusterIP services."
  default     = "10.44.0.0/20"
}

variable "labels" {
  type        = map(string)
  description = "Labels applied to primary nodes."
  default = {
    app  = "launchpad"
    pool = "primary"
  }
}

variable "catalog_namespace" {
  type        = string
  description = "Kubernetes namespace of the catalog ServiceAccount that may impersonate the Google service account."
  default     = "catalog-prod"
}

variable "catalog_kubernetes_service_account" {
  type        = string
  description = "Kubernetes ServiceAccount name created by the catalog Helm chart."
  default     = "catalog-service"
}

variable "catalog_service_account_id" {
  type        = string
  description = "Google service account id (not the email) for the catalog workload."
  default     = "lp-catalog"
}

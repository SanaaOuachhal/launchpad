variable "cluster_name" {
  type        = string
  description = "Name of the local kind cluster."
  default     = "launchpad"

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.cluster_name))
    error_message = "cluster_name must be lowercase letters, digits, and hyphens."
  }
}

variable "node_image" {
  type        = string
  description = "kindest/node image, pinned by digest to the image built for kind v0.33.0."
  default     = "kindest/node:v1.37.0@sha256:a1ed56cfb0e7b93589bdf97c8cd566405a265939e3620fc4f5de89adff580ae5"
}

variable "http_host_port" {
  type        = number
  description = "Host port mapped to the ingress NodePort 30080."
  default     = 8080
}

variable "https_host_port" {
  type        = number
  description = "Host port mapped to the ingress NodePort 30443."
  default     = 8443
}

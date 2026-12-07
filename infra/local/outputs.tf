output "cluster_name" {
  description = "kind cluster name."
  value       = kind_cluster.this.name
}

output "kubeconfig_path" {
  description = "Path of the kubeconfig written for the local cluster."
  value       = kind_cluster.this.kubeconfig_path
}

output "context_name" {
  description = "kubectl context name for the local cluster."
  value       = kind_cluster.this.context_name
}

output "argocd_namespace" {
  description = "Namespace of the Argo CD Helm release."
  value       = helm_release.argocd.namespace
}

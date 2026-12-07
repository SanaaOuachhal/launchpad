module "gke" {
  source = "../modules/gke"

  project_id          = var.project_id
  region              = var.region
  cluster_name        = var.cluster_name
  node_count          = var.node_count
  node_locations      = var.node_locations
  machine_type        = var.machine_type
  deletion_protection = var.deletion_protection
}

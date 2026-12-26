module "gke" {
  source = "../../modules/gke"

  project_id          = var.project_id
  name_prefix         = var.name_prefix
  region              = var.region
  zone                = var.zone
  machine_type        = "e2-medium"
  node_min_count      = 1
  node_max_count      = 3
  deletion_protection = false

  labels = {
    environment = "dev"
    project     = "aks-gke-platform-blueprint"
    managed_by  = "terraform"
    owner       = "eliudiaz"
  }
}

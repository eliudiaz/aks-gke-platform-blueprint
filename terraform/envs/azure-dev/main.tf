module "aks" {
  source = "../../modules/aks"

  name_prefix        = var.name_prefix
  location           = var.location
  sku_tier           = "Free"
  node_vm_size       = "Standard_D2s_v5"
  node_min_count     = 1
  node_max_count     = 3
  node_count         = 1
  availability_zones = ["1", "2", "3"]

  tags = {
    environment = "dev"
    project     = "aks-gke-platform-blueprint"
    managed_by  = "terraform"
    owner       = "eliudiaz"
  }
}

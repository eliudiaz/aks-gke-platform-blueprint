# Local backend keeps the demo self-contained. For shared environments, replace
# this block with a GCS backend authenticated via Workload Identity Federation.
#
# terraform {
#   backend "gcs" {
#     bucket = "demo-platform-tfstate"
#     prefix = "gcp-dev"
#   }
# }

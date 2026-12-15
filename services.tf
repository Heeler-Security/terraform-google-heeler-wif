# APIs enabled in the collector project. Heeler calls Google APIs as the
# collector service account and sets no quota project, so Google checks every
# call against this project as well as the project that holds the resource.
# An API that is off here makes Heeler skip that service in every project.
# Enabling an API grants no access; reads still need the IAM
# roles in iam.tf. The README lists what each API is used for.
locals {
  # Needed for federation, project discovery and API visibility. These cannot
  # be listed in var.disabled_apis.
  required_apis = [
    "cloudresourcemanager.googleapis.com", # projects, folders, organization, testIamPermissions
    "iam.googleapis.com",                  # WIF pool and provider, service accounts, roles, deny policies
    "iamcredentials.googleapis.com",       # service account impersonation from the WIF token
    "serviceusage.googleapis.com",         # enabled-API inventory that decides which projects are harvested
    "sts.googleapis.com",                  # WIF token exchange
  ]

  # One per service Heeler inventories.
  inventory_apis = [
    "aiplatform.googleapis.com",         # Vertex AI endpoints and index endpoints
    "apigateway.googleapis.com",         # API Gateway APIs and gateways
    "apikeys.googleapis.com",            # API keys
    "artifactregistry.googleapis.com",   # Artifact Registry repositories and packages, image pulls for workload analysis
    "baremetalsolution.googleapis.com",  # Bare Metal Solution instances
    "bigquery.googleapis.com",           # BigQuery datasets and tables (metadata only)
    "certificatemanager.googleapis.com", # Certificate Manager certificates, maps and map entries
    "cloudfunctions.googleapis.com",     # Cloud Functions and their IAM policies
    "cloudkms.googleapis.com",           # Cloud KMS key rings, keys and their IAM policies (CBOM, cryptography findings)
    "compute.googleapis.com",            # Compute Engine instances, disks, images, networks, firewalls, load balancing
    "container.googleapis.com",          # GKE clusters
    "dns.googleapis.com",                # Cloud DNS managed zones and policies
    "eventarc.googleapis.com",           # Eventarc triggers
    "firestore.googleapis.com",          # Firestore databases
    "logging.googleapis.com",            # Logging sinks, buckets and log-based metrics
    "memcache.googleapis.com",           # Memorystore for Memcached instances
    "monitoring.googleapis.com",         # Cloud Monitoring alert policies
    "notebooks.googleapis.com",          # Vertex AI Workbench instances
    "orgpolicy.googleapis.com",          # Organization policies, effective bucket public access prevention
    "osconfig.googleapis.com",           # OS Config vulnerability reports
    "pubsub.googleapis.com",             # Pub/Sub topics, subscriptions, schemas, snapshots and their IAM policies
    "redis.googleapis.com",              # Memorystore for Redis instances and clusters
    "run.googleapis.com",                # Cloud Run services, revisions and their IAM policies
    "secretmanager.googleapis.com",      # Secret Manager secrets (metadata only)
    "securitycenter.googleapis.com",     # Security Command Center settings
    "sqladmin.googleapis.com",           # Cloud SQL instances
    "storage.googleapis.com",            # Cloud Storage buckets and their IAM policies
    "vpcaccess.googleapis.com",          # Serverless VPC Access connectors
  ]

  baseline_apis = concat(local.required_apis, local.inventory_apis)
  enabled_apis  = setsubtract(local.baseline_apis, var.disabled_apis)
}

resource "google_project_service" "this" {
  for_each = local.enabled_apis

  project            = var.project_id
  service            = each.value
  disable_on_destroy = false

  depends_on = [data.google_project.existing, google_project.created]

  lifecycle {
    precondition {
      condition     = length(setsubtract(var.disabled_apis, local.inventory_apis)) == 0
      error_message = "disabled_apis may list only inventory APIs from the module's baseline, not the APIs federation needs: ${join(", ", local.required_apis)}."
    }
  }
}

# Version 2.2.0 and earlier declared one resource per API. Move them to the
# for_each instances so upgrading changes no existing API.
moved {
  from = google_project_service.artifactregistry
  to   = google_project_service.this["artifactregistry.googleapis.com"]
}

moved {
  from = google_project_service.cloudresourcemanager
  to   = google_project_service.this["cloudresourcemanager.googleapis.com"]
}

moved {
  from = google_project_service.compute
  to   = google_project_service.this["compute.googleapis.com"]
}

moved {
  from = google_project_service.container
  to   = google_project_service.this["container.googleapis.com"]
}

moved {
  from = google_project_service.iam
  to   = google_project_service.this["iam.googleapis.com"]
}

moved {
  from = google_project_service.iamcredentials
  to   = google_project_service.this["iamcredentials.googleapis.com"]
}

moved {
  from = google_project_service.pubsub
  to   = google_project_service.this["pubsub.googleapis.com"]
}

moved {
  from = google_project_service.serviceusage
  to   = google_project_service.this["serviceusage.googleapis.com"]
}

moved {
  from = google_project_service.sqladmin
  to   = google_project_service.this["sqladmin.googleapis.com"]
}

moved {
  from = google_project_service.storage
  to   = google_project_service.this["storage.googleapis.com"]
}

moved {
  from = google_project_service.sts
  to   = google_project_service.this["sts.googleapis.com"]
}

mock_provider "google" {
  mock_resource "google_service_account" {
    defaults = {
      email = "heeler-collector@heeler-security-test.iam.gserviceaccount.com"
      name  = "projects/heeler-security-test/serviceAccounts/heeler-collector@heeler-security-test.iam.gserviceaccount.com"
    }
  }
}

variables {
  heeler_aws_account_id = "123456789012"
  heeler_aws_iam_role   = "arn:aws:iam::123456789012:role/heeler-gcp-wif"
  org_id                = "123456789012"
  project_id            = "heeler-security-test"
}

run "baseline_api_contract" {
  command = apply

  assert {
    condition = toset(output.enabled_apis) == toset([
      "aiplatform.googleapis.com",
      "apigateway.googleapis.com",
      "apikeys.googleapis.com",
      "artifactregistry.googleapis.com",
      "baremetalsolution.googleapis.com",
      "bigquery.googleapis.com",
      "certificatemanager.googleapis.com",
      "cloudfunctions.googleapis.com",
      "cloudkms.googleapis.com",
      "cloudresourcemanager.googleapis.com",
      "compute.googleapis.com",
      "container.googleapis.com",
      "dns.googleapis.com",
      "eventarc.googleapis.com",
      "firestore.googleapis.com",
      "iam.googleapis.com",
      "iamcredentials.googleapis.com",
      "logging.googleapis.com",
      "memcache.googleapis.com",
      "monitoring.googleapis.com",
      "notebooks.googleapis.com",
      "orgpolicy.googleapis.com",
      "osconfig.googleapis.com",
      "pubsub.googleapis.com",
      "redis.googleapis.com",
      "run.googleapis.com",
      "secretmanager.googleapis.com",
      "securitycenter.googleapis.com",
      "serviceusage.googleapis.com",
      "sqladmin.googleapis.com",
      "storage.googleapis.com",
      "sts.googleapis.com",
      "vpcaccess.googleapis.com",
    ])
    error_message = "The public module must enable the supported 33-API baseline."
  }

  assert {
    condition     = alltrue([for api in google_project_service.this : api.disable_on_destroy == false])
    error_message = "Destroy must not disable APIs in the collector project."
  }
}

run "disabled_inventory_apis_are_not_enabled" {
  command = apply

  variables {
    disabled_apis = ["securitycenter.googleapis.com", "osconfig.googleapis.com"]
  }

  assert {
    condition = toset(output.enabled_apis) == toset([
      "aiplatform.googleapis.com",
      "apigateway.googleapis.com",
      "apikeys.googleapis.com",
      "artifactregistry.googleapis.com",
      "baremetalsolution.googleapis.com",
      "bigquery.googleapis.com",
      "certificatemanager.googleapis.com",
      "cloudfunctions.googleapis.com",
      "cloudkms.googleapis.com",
      "cloudresourcemanager.googleapis.com",
      "compute.googleapis.com",
      "container.googleapis.com",
      "dns.googleapis.com",
      "eventarc.googleapis.com",
      "firestore.googleapis.com",
      "iam.googleapis.com",
      "iamcredentials.googleapis.com",
      "logging.googleapis.com",
      "memcache.googleapis.com",
      "monitoring.googleapis.com",
      "notebooks.googleapis.com",
      "orgpolicy.googleapis.com",
      "pubsub.googleapis.com",
      "redis.googleapis.com",
      "run.googleapis.com",
      "secretmanager.googleapis.com",
      "serviceusage.googleapis.com",
      "sqladmin.googleapis.com",
      "storage.googleapis.com",
      "sts.googleapis.com",
      "vpcaccess.googleapis.com",
    ])
    error_message = "disabled_apis must remove exactly the listed inventory APIs."
  }
}

run "federation_apis_cannot_be_disabled" {
  command = plan

  variables {
    disabled_apis = ["sts.googleapis.com"]
  }

  expect_failures = [google_project_service.this]
}

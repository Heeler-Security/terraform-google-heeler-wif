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

run "on_by_default" {
  command = plan

  assert {
    condition     = google_organization_iam_member.bigqueryMetadataViewer[0].role == "roles/bigquery.metadataViewer"
    error_message = "BigQuery metadata access must be granted by default; without bigquery.datasets.get Heeler lists no datasets."
  }
}

run "off_grants_nothing" {
  command = plan

  variables {
    bigquery_metadata_access = false
  }

  assert {
    condition     = length(google_organization_iam_member.bigqueryMetadataViewer) == 0
    error_message = "With bigquery_metadata_access = false the module must not grant roles/bigquery.metadataViewer."
  }
}

run "null_uses_the_default" {
  command = plan

  variables {
    bigquery_metadata_access = null
  }

  assert {
    condition     = length(google_organization_iam_member.bigqueryMetadataViewer) == 1
    error_message = "A null bigquery_metadata_access must fall back to the default and grant the role."
  }
}

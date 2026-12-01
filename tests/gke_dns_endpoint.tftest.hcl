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

run "off_by_default" {
  command = plan

  assert {
    condition     = length(google_organization_iam_member.gkeDnsEndpointViewer) == 0
    error_message = "The GKE DNS endpoint grant must be off by default."
  }
}

run "on_grants_container_viewer" {
  command = plan

  variables {
    gke_dns_endpoint_access = true
  }

  assert {
    condition     = google_organization_iam_member.gkeDnsEndpointViewer[0].role == "roles/container.viewer"
    error_message = "gke_dns_endpoint_access must grant roles/container.viewer at the organization."
  }
}

# Heeler GCP Workload Identity Federation

This module configures a GCP project for a Heeler organization connection with Workload Identity Federation (WIF). Version 2 separates existing-project adoption from new-project creation so Terraform never needs to own a customer project just to configure Heeler. Its IAM grants are organization-scoped; use the documented manual setup for a project-scoped Heeler connection.

## Requirements

- Terraform `>= 1.7.5, < 2.0.0`
- HashiCorp Google provider `>= 6.22.0, < 9.0.0`

The tested compatibility matrix is:

| Terraform | Google provider |
| --- | --- |
| 1.7.5 | 6.22.0 |
| 1.16.1 | 8.1.0 |

## Use an existing project (default)

Existing-project mode reads the project to verify it exists and derives its organization for IAM grants. It does not add the project to Terraform state or manage its name, organization placement, billing association, or deletion lifecycle. Terraform also leaves the APIs enabled by this module active when the module is destroyed.

```hcl
module "heeler" {
  source  = "Heeler-Security/heeler-wif/google"
  version = "~> 2.3"

  project_id            = "existing-heeler-project"
  heeler_aws_iam_role   = "arn:aws:iam::168777450829:role/heeler-gcp-wif"
  heeler_aws_account_id = "168777450829"
}
```

Run `terraform plan` and confirm that there is no `google_project` resource in the planned changes. No project import is required in version 2.

## Create a project

Creation is opt-in and requires an explicit billing account:

```hcl
module "heeler" {
  source  = "Heeler-Security/heeler-wif/google"
  version = "~> 2.3"

  project_id            = "new-heeler-project"
  org_id                = "123456789012"
  heeler_aws_iam_role   = "arn:aws:iam::168777450829:role/heeler-gcp-wif"
  heeler_aws_account_id = "168777450829"

  create_project  = true
  project_name    = "Heeler Security"
  billing_account = "ABCDEF-123456-ABCDEF"
}
```

The created project uses `deletion_policy = "ABANDON"`. Destroying the module removes the project from Terraform state but does not delete it. Delete the project separately only when that is your explicit intent.

## Upgrade from 1.0.2

Version 2 is a major release because version 1 always managed `google_project.heeler`.

The safe default is adoption. When upgrading without `create_project = true`, the module's Terraform `removed` block removes the old `google_project.heeler` address from state with `destroy = false`. The real GCP project is retained and becomes customer-managed. Review the plan for this message before applying:

```text
google_project.heeler will no longer be managed by Terraform, but will not be destroyed
```

To continue managing a project that version 1 created:

1. Add `create_project = true`, the project's current `project_name`, and its current `billing_account` to the module block.
2. Upgrade the module and initialize it.
3. Move the existing state address before planning:

   ```bash
   terraform state mv \
     'module.heeler.google_project.heeler' \
     'module.heeler.google_project.created[0]'
   ```

4. Run `terraform plan` and review every project change before applying.

If the module is used directly rather than through `module "heeler"`, omit the `module.heeler.` prefix from both state addresses.

## Inputs

| Name | Description | Type | Default | Required |
|---|---|---|---|:---:|
| `project_id` | Project where WIF and the collector are configured. | `string` | — | yes |
| `org_id` | Organization where a new project will be created; derived from an existing project. | `string` | `null` | no |
| `heeler_aws_iam_role` | Heeler IAM role ARN used by WIF. | `string` | — | yes |
| `heeler_aws_account_id` | AWS account containing the Heeler IAM role. | `string` | — | yes |
| `create_project` | Create and manage `project_id`; leave false to use an existing project without managing it. | `bool` | `false` | no |
| `project_name` | Display name for a project created by the module. | `string` | `"Heeler Security"` | no |
| `billing_account` | Billing account required for a project created by the module. | `string` | `null` | no |
| `bigquery_metadata_access` | Grant `roles/bigquery.metadataViewer` at the organization, so Heeler can inventory BigQuery datasets and tables (metadata only, no table data). `roles/iam.securityReviewer` lacks `bigquery.datasets.get`, without which BigQuery lists no datasets. Set to `false` if the organization does not use BigQuery. | `bool` | `true` | no |
| `gke_dns_endpoint_access` | Grant `roles/container.viewer` at the organization (adds `container.clusters.connect`). Only needed for GKE clusters reachable only through their DNS endpoint. | `bool` | `false` | no |
| `disabled_apis` | Inventory APIs from the [baseline](#enabled-api-baseline) not to enable, for example when an organization policy restricts which services a project can use. Heeler skips the matching service in every project. The federation APIs cannot be listed. | `set(string)` | `[]` | no |

## Outputs

| Name | Description |
|---|---|
| `collector_service_account_email` | Heeler collector service-account email. |
| `enabled_apis` | Sorted API set enabled by the module in the collector project. |
| `workload_identity_pool` | Full Workload Identity Pool resource name. |
| `workload_identity_provider` | Full Workload Identity Provider resource name. |
| `workload_identity_config` | External-account JSON to paste into Heeler. |

After apply, copy the connection configuration with:

```bash
terraform output -raw workload_identity_config
```

## Enabled API baseline

The module enables every API Heeler calls in the collector project (`project_id`). Heeler calls Google APIs as the collector service account and sets no quota project, so Google checks each call against the collector project as well as the project that holds the resource. An API that is off in the collector project makes Heeler skip that service in every project, and the calls fail with `403 SERVICE_DISABLED` naming the collector project as the consumer. In each harvested project, Heeler reads only the services whose APIs that project already uses; the module does not change other projects.

Enabling an API grants no access: Heeler's reads still need the IAM roles the module grants. Several of these APIs can be enabled only in a project linked to a billing account.

| API | Group | Heeler uses it for |
| --- | --- | --- |
| `cloudresourcemanager.googleapis.com` | Federation | Projects, folders and the organization; permission checks |
| `iam.googleapis.com` | Federation | WIF pool and provider, service accounts, roles, deny policies |
| `iamcredentials.googleapis.com` | Federation | Service account impersonation from the WIF token |
| `serviceusage.googleapis.com` | Federation | Enabled-API inventory that decides which projects are harvested |
| `sts.googleapis.com` | Federation | WIF token exchange |
| `aiplatform.googleapis.com` | Inventory | Vertex AI endpoints and index endpoints |
| `apigateway.googleapis.com` | Inventory | API Gateway APIs and gateways |
| `apikeys.googleapis.com` | Inventory | API keys |
| `artifactregistry.googleapis.com` | Inventory | Artifact Registry repositories and packages; image pulls for workload analysis |
| `baremetalsolution.googleapis.com` | Inventory | Bare Metal Solution instances |
| `bigquery.googleapis.com` | Inventory | BigQuery datasets and tables (metadata only) |
| `certificatemanager.googleapis.com` | Inventory | Certificate Manager certificates, maps and map entries |
| `cloudfunctions.googleapis.com` | Inventory | Cloud Functions and their IAM policies |
| `cloudkms.googleapis.com` | Inventory | Cloud KMS key rings, keys and their IAM policies, used by the CBOM and cryptography findings |
| `compute.googleapis.com` | Inventory | Compute Engine instances, disks, images, networks, firewalls and load balancing |
| `container.googleapis.com` | Inventory | GKE clusters |
| `dns.googleapis.com` | Inventory | Cloud DNS managed zones and policies |
| `eventarc.googleapis.com` | Inventory | Eventarc triggers |
| `firestore.googleapis.com` | Inventory | Firestore databases |
| `logging.googleapis.com` | Inventory | Logging sinks, buckets and log-based metrics |
| `memcache.googleapis.com` | Inventory | Memorystore for Memcached instances |
| `monitoring.googleapis.com` | Inventory | Cloud Monitoring alert policies |
| `notebooks.googleapis.com` | Inventory | Vertex AI Workbench instances |
| `orgpolicy.googleapis.com` | Inventory | Organization policies, including each project's effective bucket public access prevention |
| `osconfig.googleapis.com` | Inventory | OS Config vulnerability reports |
| `pubsub.googleapis.com` | Inventory | Pub/Sub topics, subscriptions, schemas, snapshots and their IAM policies |
| `redis.googleapis.com` | Inventory | Memorystore for Redis instances and clusters |
| `run.googleapis.com` | Inventory | Cloud Run services, revisions and their IAM policies |
| `secretmanager.googleapis.com` | Inventory | Secret Manager secrets (metadata only) |
| `securitycenter.googleapis.com` | Inventory | Security Command Center settings |
| `sqladmin.googleapis.com` | Inventory | Cloud SQL instances |
| `storage.googleapis.com` | Inventory | Cloud Storage buckets and their IAM policies |
| `vpcaccess.googleapis.com` | Inventory | Serverless VPC Access connectors |

Project and organization connections use the same baseline. To leave out inventory APIs, for example when an organization policy restricts which services a project can use, list them in `disabled_apis`. The federation APIs cannot be left out.

APIs remain enabled when the module is destroyed to avoid disrupting other workloads in the project.

## Upgrading Terraform or the provider

Keep Terraform and the Google provider within the supported ranges above, run `terraform init -upgrade`, and review `terraform plan` before applying. Do not move to Google provider 9.x or Terraform 2.x until the module publishes a compatible tested range. CI runs the module contract suite at both ends of the tested matrix.

## Validate the module

```bash
terraform fmt -check -recursive
terraform init
terraform validate
terraform test
./tests/assert-api-resources.sh
./tests/assert-clean-upgrade-plan.sh
```

# Changelog

## 2.3.0

- Enable every API Heeler calls in the collector project: 33 APIs, up from 11. The 22 added APIs are `aiplatform`, `apigateway`, `apikeys`, `baremetalsolution`, `bigquery`, `certificatemanager`, `cloudfunctions`, `cloudkms`, `dns`, `eventarc`, `firestore`, `logging`, `memcache`, `monitoring`, `notebooks`, `orgpolicy`, `osconfig`, `redis`, `run`, `secretmanager`, `securitycenter` and `vpcaccess`. Google checks each of Heeler's calls against the collector project, so without them Heeler skipped those services in every project with `403 SERVICE_DISABLED`.
- Add `disabled_apis` to leave out inventory APIs, for example when an organization policy restricts which services a project can use.
- `google_project_service` is now one `for_each` resource keyed by API. `moved` blocks carry the 11 existing APIs over, so upgrading only adds the new APIs.
- The `enabled_apis` output lists the APIs enabled in the collector project.

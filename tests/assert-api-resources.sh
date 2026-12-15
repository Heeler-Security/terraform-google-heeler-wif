#!/usr/bin/env sh
set -eu

api_count="$(awk '/^[[:space:]]*"[a-z]+\.googleapis\.com",/ { count++ } END { print count + 0 }' services.tf)"
if [ "$api_count" -ne 33 ]; then
  echo "Expected exactly 33 baseline APIs in services.tf, found $api_count." >&2
  exit 1
fi

actual_apis="$(mktemp)"
expected_apis="$(mktemp)"
trap 'rm -f "$actual_apis" "$expected_apis"' EXIT

sed -n 's/^[[:space:]]*"\([a-z]*\.googleapis\.com\)",.*/\1/p' services.tf | sort >"$actual_apis"

printf '%s\n' \
  aiplatform.googleapis.com \
  apigateway.googleapis.com \
  apikeys.googleapis.com \
  artifactregistry.googleapis.com \
  baremetalsolution.googleapis.com \
  bigquery.googleapis.com \
  certificatemanager.googleapis.com \
  cloudfunctions.googleapis.com \
  cloudkms.googleapis.com \
  cloudresourcemanager.googleapis.com \
  compute.googleapis.com \
  container.googleapis.com \
  dns.googleapis.com \
  eventarc.googleapis.com \
  firestore.googleapis.com \
  iam.googleapis.com \
  iamcredentials.googleapis.com \
  logging.googleapis.com \
  memcache.googleapis.com \
  monitoring.googleapis.com \
  notebooks.googleapis.com \
  orgpolicy.googleapis.com \
  osconfig.googleapis.com \
  pubsub.googleapis.com \
  redis.googleapis.com \
  run.googleapis.com \
  secretmanager.googleapis.com \
  securitycenter.googleapis.com \
  serviceusage.googleapis.com \
  sqladmin.googleapis.com \
  storage.googleapis.com \
  sts.googleapis.com \
  vpcaccess.googleapis.com >"$expected_apis"

if ! diff -u "$expected_apis" "$actual_apis"; then
  echo "services.tf does not declare the exact supported 33-API baseline." >&2
  exit 1
fi

# SYBTE CI/CD Pipeline

## Current status

The staging CI workflow is an inactive template.
It must not be activated until the shared repository
structure and team approval are confirmed.

## Build configurations

- Backend runtime
- Backend database migrations
- Frontend runtime
- Idea Engine runtime

All images target Linux AMD64.

## Security controls

- Manual workflow trigger
- Read-only GitHub repository permissions
- Pinned checkout action
- Checkout credentials are not persisted
- Placeholder frontend build configuration
- No Azure credentials or production secrets
- No container publishing or Azure deployment

## Local validation - 15 December 2026

The following checks passed:

- YAML parsing
- Manual trigger verification
- Repository permission verification
- Four-component build matrix verification
- Bash syntax validation

The workflow has not been executed on GitHub Actions.

## Outstanding implementation

- Confirm shared repository structure and source paths
- Automate functional integration tests
- Add container vulnerability scanning
- Configure Azure authentication using workload identity federation
- Configure ACR image publishing
- Configure staging deployment approval
- Automate database migrations and deployment verification
- Document rollback procedures

Production deployment is outside the scope of this draft.

## Reusable functional test automation

Script: ci/smoke-test.sh

Run locally from the repository root:

    bash ci/smoke-test.sh

Local validation passed on 15 December 2026.

The script supports configurable application image tags
and uses a temporary isolated PostgreSQL environment.

All 30 database migrations and the tested application
endpoints passed. Resource cleanup was independently verified.

Integration of this script into GitHub Actions remains
pending.

## Integrated CI workflow

Updated: 15 December 2026

The inactive workflow now contains two jobs:

1. Application integration
   - Build backend, migration and frontend images
   - Prepare PostgreSQL test image
   - Execute automated functional smoke tests
   - Verify temporary resource cleanup

2. Idea Engine
   - Build and verify the container image

The application images and their integration tests run
within the same job to avoid cross-runner image dependencies.

Local validation passed for:

- YAML syntax
- Manual workflow trigger
- Read-only repository permissions
- Both CI job configurations
- Application build and smoke test connections
- Idea Engine build configuration
- Cleanup scheduling
- Workflow shell syntax

Actual GitHub Actions execution remains unverified.
Repository paths and runner capacity require confirmation
before workflow activation.

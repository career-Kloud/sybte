# Staging Infrastructure

Reusable resource definitions are maintained in ../modules.

## Deployment stages

1. main.bicep - Foundation, networking, identities and App Service Plans.
2. registry.bicep - Azure Container Registry.
3. database.bicep - PostgreSQL per workload.
4. applications.bicep - Application services.
5. apim.bicep - API Management bootstrap.
6. monitoring.bicep - Diagnostics and alerts.

Environment-specific parameters are supplied separately.
Credentials must not be committed to source control.

Each stage requires its prerequisites and Azure What-If review
before deployment. Production deployment is outside the current scope.

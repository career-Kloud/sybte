# Staging Infrastructure

Reusable resource definitions are maintained in ../modules.

## Deployment stages

1. main.bicep - Foundation, networking, identities and App Service Plans.
2. registry.bicep - Azure Container Registry.
3. access.bicep - Managed identity access to ACR and approved Key Vault secrets.
4. database.bicep - PostgreSQL per workload.
5. applications.bicep - Application services.
6. apim.bicep - API Management bootstrap.
7. monitoring.bicep - Diagnostics and alerts.

Environment-specific parameters are supplied separately.
Credentials must not be committed to source control.

Each stage requires its prerequisites and Azure What-If review
before deployment. Production deployment is outside the current scope.

## Workload access

The access stage uses the existing frontend, backend and Idea Engine
managed identities.

- AcrPull is assigned at the container registry scope when explicitly enabled.
- The registry must use the compatible registry RBAC permission mode.
- Key Vault Secrets User is assigned only to explicitly approved existing secrets.
- Secret name lists default to empty.
- Registry pull assignments default to disabled.
- Existing networking and public access settings are unchanged.
- Principal IDs must be retrieved from the target Azure environment
  and supplied as parameters.
- Disabling an assignment in the template does not revoke an existing
  assignment under incremental deployment mode.

## Validation

From the repository root, compile both Bicep templates:

```bash
az bicep build --file infrastructure/modules/workload-access.bicep
az bicep build --file infrastructure/staging/access.bicep
git diff --check
```

Before deployment, retrieve and verify the three existing managed identity
principal IDs from the approved staging resource group.

Supply them using frontendPrincipalId, backendPrincipalId and
ideaEnginePrincipalId.

Run Azure What-If with ProviderNoRbac validation for a read-permission
preview. For registry-only access, set grantRegistryPull=true and leave
all secret name lists empty.

Expected initial registry-only preview:

- Three AcrPull role assignments to create.
- No resource modifications or deletions.
- No Key Vault role assignments.
- No unsupported resource changes.

## Deployment authorisation

Role assignment creation requires
Microsoft.Authorization/roleAssignments/write at the relevant scope.

The reviewed access stage must be deployed by an authorised administrator
or an appropriately delegated deployment identity.

Successful What-If validation with ProviderNoRbac does not establish
permission to deploy role assignments.

Do not deploy before approval.

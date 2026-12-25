# sybte
repository for the south yorkshire black tech expo vercel migration

## Azure Staging Migration

This branch contains the infrastructure and CI/CD
preparation for the SYBTE migration to Microsoft Azure.

### Included components

- Azure Bicep and ARM deployment templates
- Private networking and managed identity configuration
- Container Registry and PostgreSQL templates
- App Service and API Management templates
- Azure monitoring configuration
- Container build and automated integration test scripts
- CI workflow example

### Deployment status

Local application integration testing has been completed
separately. Azure staging deployment and cloud validation
remain pending.

Application source code is maintained separately.
The CI workflow example requires authorised application
sources before it can be activated.

No production credentials or live deployment parameters
are included.


### To deploy the code run the following command

az deployment group create \
  --name staging-infrastructure \
  --resource-group rg-compute\
  --template-file infrastructure/staging/main.bicep \
  --parameters \
    vnetAddressPrefix='10.0.0.0/16' \
    frontendSubnetPrefix='10.0.1.0/24' \
    backendSubnetPrefix='10.0.2.0/24' \
    ideaEngineSubnetPrefix='10.0.3.0/24' \
    privateEndpointsSubnetPrefix='10.0.4.0/24' \
    apimIntegrationSubnetPrefix='10.0.5.0/24' \
  --mode Incremental
#!/bin/bash

set -euo pipefail

RESOURCE_GROUP="rg-compute"

DEPLOYMENTS=(
  "staging-vnet-rgcompute"
  "main"
  "staging-infrastructure-rgcompute"
  "staging-appservice-plans"
  "staging-foundation-rgcompute"
  "staging-identities-rgcompute"
  "staging-private-dns-rgcompute"
  "staging-app-private-dns-rgcompute"
  "staging-keyvault-private-rgcompute"
)

for DEPLOYMENT in "${DEPLOYMENTS[@]}"; do

  EXISTS=$(az deployment group show \
    --resource-group "$RESOURCE_GROUP" \
    --name "$DEPLOYMENT" \
    --query name \
    --output tsv 2>/dev/null || true)

  if [[ -n "$EXISTS" ]]; then
    echo "Deleting deployment history: $DEPLOYMENT"

    az deployment group delete \
      --resource-group "$RESOURCE_GROUP" \
      --name "$DEPLOYMENT"
  else
    echo "Deployment not found: $DEPLOYMENT"
  fi

done

echo "Selected deployment history cleanup completed."
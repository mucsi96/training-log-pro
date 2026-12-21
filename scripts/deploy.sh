#!/bin/bash

set -euo pipefail

: "${AZURE_KEYVAULT_NAME:?Environment variable AZURE_KEYVAULT_NAME is required}"
: "${SERVER_IMAGE:?Set the versioned server image to deploy}"
if [[ ! "$SERVER_IMAGE" =~ ^ghcr\.io/.+(:[1-9][0-9]*|@sha256:[a-f0-9]{64})$ ]]; then
    printf '%s\n' 'SERVER_IMAGE must use GHCR with a release version or sha256 digest.' >&2
    exit 1
fi

AZURE_KEYVAULT_ENDPOINT="https://${AZURE_KEYVAULT_NAME}.vault.azure.net/"
SERVER_RELEASE_NAME=training-log-server
CLIENT_RELEASE_NAME=training-log-client

# Create a temporary file in /dev/shm (RAM) to avoid writing to disk
KUBECONFIG=$(mktemp /dev/shm/kubeconfig.XXXXXX)
export KUBECONFIG

# Ensure the temporary file is deleted when the script exits
trap 'rm -f "$KUBECONFIG"' EXIT

"$(dirname "$0")/pull_kubeconfig.sh"

HOSTNAME=$(az keyvault secret show --vault-name "$AZURE_KEYVAULT_NAME" --name hostname --query value -o tsv)
API_CLIENT_ID=$(az keyvault secret show --vault-name "$AZURE_KEYVAULT_NAME" --name api-client-id --query value -o tsv)
AUTH_CONFIG=$(az keyvault secret show --vault-name "$AZURE_KEYVAULT_NAME" --name forward-auth-config --query value -o tsv)
AUTH_RELEASE=$(jq -er '.release_name | select(type == "string" and length > 0)' <<<"$AUTH_CONFIG")
PROXY_AUTH=$(jq -ce '.auth | select(.proxyService | type == "string" and length > 0) | select(.proxyPort | type == "number") | select(.mode == "api-token")' <<<"$AUTH_CONFIG")
CLIENT_STORAGE_CONFIG=$(az keyvault secret show --vault-name "$AZURE_KEYVAULT_NAME" --name client-storage-config --query value -o tsv)
CLIENT_ORIGIN=$(jq -er '.hostname | select(test("^[a-z0-9.-]+\\.web\\.core\\.windows\\.net$"))' <<<"$CLIENT_STORAGE_CONFIG")

echo "Updating Helm repositories..."
# The mucsi96 charts no longer bundle Prometheus exporter sidecars or
# ServiceMonitors (client-app >= 22.0.0, spring-app >= 30.0.0).
# spring-app 38.0.0 routes only /api to port 8080 without a rewrite: the server
# serves its controllers under /api itself and Actuator at /actuator on the same
# port (in-cluster only). It no longer accepts basePath or springActuatorPort.
helm repo add mucsi96 https://mucsi96.github.io/k8s-helm-charts --force-update

springAppChartVersion=38.0.0
staticClientAppChartVersion=5.0.0
helm status "$AUTH_RELEASE" --namespace training-log >/dev/null
helm show chart mucsi96/spring-app --version "$springAppChartVersion" >/dev/null
helm show chart mucsi96/static-client-app --version "$staticClientAppChartVersion" >/dev/null

# More-specific routes retain API-key and one-time-token integration handlers.
helm upgrade training-log-integrations "$(dirname "$0")/../deploy/integrations" \
    --install --reset-values --namespace training-log --set-string host="$HOSTNAME" --wait

echo "Deploying server: $SERVER_IMAGE using spring-app chart $springAppChartVersion"

# spring-app 38 does not expose Deployment strategy. Stop the bytea-only pod
# before publishing metadata-only rows, and retain this policy on later upgrades.
SERVER_DEPLOYMENT=$(kubectl get deployment "$SERVER_RELEASE_NAME" -n training-log --ignore-not-found -o name)
if [[ -n "$SERVER_DEPLOYMENT" ]]; then
    kubectl patch deployment "$SERVER_RELEASE_NAME" -n training-log --type merge \
        -p '{"spec":{"strategy":{"type":"Recreate","rollingUpdate":null}}}'
fi

# The 2026-11-06 p07 audit measured a 199Mi median working set over 75h.
# Reserve 256Mi (29% above that baseline), including active file-backed pages.
# The separate 384Mi limit covers the measured 310Mi peak and retains room
# for the 256Mi heap cap plus native overhead.

helm upgrade $SERVER_RELEASE_NAME mucsi96/spring-app \
    --install \
    --namespace training-log \
    --reset-values \
    --version $springAppChartVersion \
    --set-string image="$SERVER_IMAGE" \
    --set host=$HOSTNAME \
    --set-json auth="$PROXY_AUTH" \
    --set clientId=$API_CLIENT_ID \
    --set serviceAccountName=training-log-api-workload-identity \
    --set env.AZURE_KEYVAULT_ENDPOINT=$AZURE_KEYVAULT_ENDPOINT \
    --set env.STORAGE_DIRECTORY=/app/storage \
    --set 'persistentVolumeClaims[0].name=training-log-pvc' \
    --set 'persistentVolumeClaims[0].accessMode=ReadWriteOnce' \
    --set 'persistentVolumeClaims[0].volumeName=training-log-app' \
    --set 'persistentVolumeClaims[0].mountPath=/app/storage' \
    --set 'persistentVolumeClaims[0].storageClassName=' \
    --set 'persistentVolumeClaims[0].storage=5Gi' \
    --set resources.requests.memory=256Mi \
    --set resources.requests.cpu=100m \
    --set resources.limits.memory=384Mi \
    --set resources.limits.cpu=500m \
    --wait \
    --timeout 10m

kubectl patch deployment "$SERVER_RELEASE_NAME" -n training-log --type merge \
    -p '{"spec":{"strategy":{"type":"Recreate","rollingUpdate":null}}}'

echo "Deploying static client gateway using chart $staticClientAppChartVersion"

helm upgrade $CLIENT_RELEASE_NAME mucsi96/static-client-app \
    --install \
    --namespace training-log \
    --reset-values \
    --version $staticClientAppChartVersion \
    --set-string staticOrigin="$CLIENT_ORIGIN" \
    --set host=$HOSTNAME \
    --set-json auth="$PROXY_AUTH" \
    --wait \
    --timeout 10m

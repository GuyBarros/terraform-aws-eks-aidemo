#!/usr/bin/env bash
# Generates deploy-k8s/*.env from environment variables.
#
# Secrets are never hardcoded here: required credentials must be exported in
# your shell before running this script, or it exits with an error listing
# what's missing. Non-secret values fall back to sane defaults and can be
# overridden the same way (export VAR=... before running).
#
# Usage:
#   export WATSONX_APIKEY=...
#   export WATSONX_PROJECT_ID=...
#   export IDENTITY_BROKER_OBO_CLIENT_ID=...
#   export IDENTITY_BROKER_OBO_CLIENT_SECRET=...
#   export USER_MCP_DB_PASSWORD=...
#   export IBM_VERIFY_CLIENT_ID=...
#   export IBM_VERIFY_CLIENT_SECRET=...
#   ./deploy-k8s/generate-envs.sh

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

missing=()
require() {
  local var_name="$1"
  if [ -z "${!var_name:-}" ]; then
    missing+=("$var_name")
  fi
}

# ── Required secrets: no defaults, must come from the environment ───────────
require WATSONX_APIKEY
require WATSONX_PROJECT_ID
require IDENTITY_BROKER_OBO_CLIENT_ID
require IDENTITY_BROKER_OBO_CLIENT_SECRET
require USER_MCP_DB_PASSWORD
require IBM_VERIFY_CLIENT_ID
require IBM_VERIFY_CLIENT_SECRET

if [ "${#missing[@]}" -gt 0 ]; then
  echo "Missing required environment variables:" >&2
  printf '  %s\n' "${missing[@]}" >&2
  exit 1
fi

# SESSION_PASSWORD is a locally-generated app secret (not issued by an IdP),
# so auto-generate one if the caller didn't supply it.
: "${SESSION_PASSWORD:=$(openssl rand -base64 32)}"

# ── Shared defaults ───────────────────────────────────────────────────────
: "${VERIFY_BASE_URL:=https://guybarros.verify.ibm.com}"

# ── ai-agent.env defaults ─────────────────────────────────────────────────
: "${WATSONX_URL:=https://us-south.ml.cloud.ibm.com}"
: "${LANGCHAIN_MODEL:=ibm:openai/gpt-oss-120b}"
: "${OBO_ROLE_NAME:=agent-runtime}"
: "${BYPASS_AUTH_TOKEN_EXCHANGE:=false}"
: "${AI_AGENT_HOST:=0.0.0.0}"
: "${AI_AGENT_PORT:=8000}"
: "${AI_AGENT_LOG_LEVEL:=INFO}"
: "${USER_MCP_URL:=http://user-mcp.default.svc.cluster.local:8090/mcp}"
: "${TOKEN_EXCHANGE_URL:=http://token-exchange.default.svc.cluster.local:8080/v1/identity/obo-token}"
: "${TOKEN_EXCHANGE_TIMEOUT_SECONDS:=10}"

cat > ai-agent.env <<EOF
WATSONX_APIKEY=${WATSONX_APIKEY}
WATSONX_PROJECT_ID=${WATSONX_PROJECT_ID}
WATSONX_URL=${WATSONX_URL}
LANGCHAIN_MODEL=${LANGCHAIN_MODEL}
OBO_ROLE_NAME=${OBO_ROLE_NAME}
BYPASS_AUTH_TOKEN_EXCHANGE=${BYPASS_AUTH_TOKEN_EXCHANGE}
HOST=${AI_AGENT_HOST}
PORT=${AI_AGENT_PORT}
LOG_LEVEL=${AI_AGENT_LOG_LEVEL}
USER_MCP_URL=${USER_MCP_URL}
ACTOR_TOKEN_PATH="\$(pwd)/.local/actor-token"
TOKEN_EXCHANGE_URL=${TOKEN_EXCHANGE_URL}
TOKEN_EXCHANGE_TIMEOUT_SECONDS=${TOKEN_EXCHANGE_TIMEOUT_SECONDS}
EOF
echo "wrote ai-agent.env"

# ── token-exchange.env defaults ──────────────────────────────────────────
: "${IDENTITY_BROKER_VERIFY_BASE_URL:=${VERIFY_BASE_URL}}"
: "${UVICORN_HOST:=0.0.0.0}"
: "${UVICORN_PORT:=8080}"
: "${VAULT_ADDR:=http://vault.default.svc.cluster.local:8200}"

cat > token-exchange.env <<EOF
IDENTITY_BROKER_VERIFY_BASE_URL=${IDENTITY_BROKER_VERIFY_BASE_URL}
IDENTITY_BROKER_OBO_CLIENT_ID=${IDENTITY_BROKER_OBO_CLIENT_ID}
IDENTITY_BROKER_OBO_CLIENT_SECRET=${IDENTITY_BROKER_OBO_CLIENT_SECRET}
UVICORN_HOST=${UVICORN_HOST}
UVICORN_PORT=${UVICORN_PORT}
VAULT_ADDR=${VAULT_ADDR}
EOF
echo "wrote token-exchange.env"

# ── user-mcp.env defaults ─────────────────────────────────────────────────
: "${USER_MCP_PG_URL:=postgresql://postgres.default.svc.cluster.local:5432/users?sslmode=disable}"
: "${USER_BACKEND:=postgres}"
: "${USER_MCP_DB_AUTH_MODE:=vault}"
: "${USER_MCP_DB_USER:=postgres}"
: "${USER_MCP_AUTO_MIGRATE:=true}"
: "${USER_MCP_VERIFY_BASE_URL:=${VERIFY_BASE_URL}}"
: "${USER_MCP_AUDIENCE:=urn:ibm:identity:verify}"
: "${USER_MCP_HOST:=0.0.0.0}"
: "${USER_MCP_PORT:=8090}"
: "${USER_MCP_PATH:=/mcp}"
: "${USER_MCP_LOG_LEVEL:=DEBUG}"
: "${USER_MCP_VERIFY_JWKS_URL:=${USER_MCP_VERIFY_BASE_URL}/oauth2/jwks}"
: "${USER_MCP_ISSUER:=${USER_MCP_VERIFY_BASE_URL}/oauth2}"
: "${USER_MCP_JWKS_CACHE_SECONDS:=3600}"
: "${USER_MCP_BYPASS_AUTH:=false}"
: "${USER_MCP_ALLOW_UNAUTH_DISCOVERY:=false}"
: "${USER_MCP_VAULT_ADDR:=https://vault.vault.svc:8200}"
: "${USER_MCP_VAULT_NAMESPACE:=root}"
: "${USER_MCP_VAULT_VERIFY_TLS:=false}"
: "${USER_MCP_VAULT_TIMEOUT_SECONDS:=10}"
: "${USER_MCP_VAULT_JWT_PATH:=jwt-user-mcp}"
: "${USER_MCP_VAULT_JWT_READ_ROLE:=user-mcp-read}"
: "${USER_MCP_VAULT_JWT_WRITE_ROLE:=user-mcp-write}"
: "${USER_MCP_VAULT_DB_READ_PATH:=database/creds/user-mcp-read-role}"
: "${USER_MCP_VAULT_DB_WRITE_PATH:=database/creds/user-mcp-write-role}"
: "${USER_MCP_METABASE_URL:=https://jolly-barnacle.metabaseapp.com/api/agent}"
: "${USER_MCP_VAULT_METABASE_JWT_READ_ROLE:=user-mcp-read}"
: "${USER_MCP_VAULT_METABASE_JWT_WRITE_ROLE:=user-mcp-write}"
: "${USER_MCP_VAULT_METABASE_READ_PATH:=metabase/creds/read-only}"
: "${USER_MCP_VAULT_METABASE_WRITE_PATH:=metabase/creds/creators}"

cat > user-mcp.env <<EOF
USER_MCP_PG_URL="${USER_MCP_PG_URL}"
USER_BACKEND=${USER_BACKEND}
USER_MCP_DB_AUTH_MODE=${USER_MCP_DB_AUTH_MODE}
USER_MCP_DB_USER=${USER_MCP_DB_USER}
USER_MCP_DB_PASSWORD="${USER_MCP_DB_PASSWORD}"
USER_MCP_AUTO_MIGRATE=${USER_MCP_AUTO_MIGRATE}   # optional: lets user-mcp create the table
USER_MCP_VERIFY_BASE_URL=${USER_MCP_VERIFY_BASE_URL}
USER_MCP_AUDIENCE=${USER_MCP_AUDIENCE}
# ── HTTP / Process ────────────────────────────────────────────────────────────
USER_MCP_HOST=${USER_MCP_HOST}
USER_MCP_PORT=${USER_MCP_PORT}
USER_MCP_PATH=${USER_MCP_PATH}
USER_MCP_LOG_LEVEL=${USER_MCP_LOG_LEVEL}

# ── Auth ──────────────────────────────────────────────────────────────────────
# IBM Verify base URL, e.g. https://<tenant>.verify.ibm.com
USER_MCP_VERIFY_BASE_URL=${USER_MCP_VERIFY_BASE_URL}
# Optional: explicit JWKS URL (defaults to {VERIFY_BASE_URL}/oauth2/jwks)
USER_MCP_VERIFY_JWKS_URL=${USER_MCP_VERIFY_JWKS_URL}
# Required aud claim value (the MCP server's client ID in IBM Verify)
USER_MCP_AUDIENCE=user-mcp
# Required iss claim value (defaults to USER_MCP_VERIFY_BASE_URL)
USER_MCP_ISSUER=${USER_MCP_ISSUER}
USER_MCP_JWKS_CACHE_SECONDS=${USER_MCP_JWKS_CACHE_SECONDS}
# Set true to skip JWT validation in local dev
USER_MCP_BYPASS_AUTH=${USER_MCP_BYPASS_AUTH}
# Set true to allow tools/list without Authorization header (mesh-secured deploys only)
USER_MCP_ALLOW_UNAUTH_DISCOVERY=${USER_MCP_ALLOW_UNAUTH_DISCOVERY}

# ── Vault ─────────────────────────────────────────────────────────────────────
USER_MCP_VAULT_ADDR=${USER_MCP_VAULT_ADDR}
USER_MCP_VAULT_NAMESPACE=${USER_MCP_VAULT_NAMESPACE}
USER_MCP_VAULT_VERIFY_TLS=${USER_MCP_VAULT_VERIFY_TLS}
USER_MCP_VAULT_TIMEOUT_SECONDS=${USER_MCP_VAULT_TIMEOUT_SECONDS}
# JWT auth method mount path in Vault
USER_MCP_VAULT_JWT_PATH=${USER_MCP_VAULT_JWT_PATH}
USER_MCP_VAULT_JWT_READ_ROLE=${USER_MCP_VAULT_JWT_READ_ROLE}
USER_MCP_VAULT_JWT_WRITE_ROLE=${USER_MCP_VAULT_JWT_WRITE_ROLE}
USER_MCP_VAULT_DB_READ_PATH=${USER_MCP_VAULT_DB_READ_PATH}
USER_MCP_VAULT_DB_WRITE_PATH=${USER_MCP_VAULT_DB_WRITE_PATH}

# ── Metabase (optional) ───────────────────────────────────────────────────────
# Leave empty to disable Metabase tools
USER_MCP_METABASE_URL=${USER_MCP_METABASE_URL}
USER_MCP_VAULT_METABASE_JWT_READ_ROLE=${USER_MCP_VAULT_METABASE_JWT_READ_ROLE}
USER_MCP_VAULT_METABASE_JWT_WRITE_ROLE=${USER_MCP_VAULT_METABASE_JWT_WRITE_ROLE}
USER_MCP_VAULT_METABASE_READ_PATH=${USER_MCP_VAULT_METABASE_READ_PATH}
USER_MCP_VAULT_METABASE_WRITE_PATH=${USER_MCP_VAULT_METABASE_WRITE_PATH}
EOF
echo "wrote user-mcp.env"

# ── web-app.env defaults ──────────────────────────────────────────────────
: "${IBM_VERIFY_TENANT_URL:=${VERIFY_BASE_URL}}"
: "${IBM_VERIFY_REDIRECT_URI:=http://localhost:8080/api/auth/callback}"
: "${IBM_VERIFY_SCOPES:=openid profile email Agent.Invoke}"
: "${AI_AGENT_API_URL:=http://ai-agent.default.svc.cluster.local:8000}"

cat > web-app.env <<EOF
IBM_VERIFY_CLIENT_ID=${IBM_VERIFY_CLIENT_ID}
IBM_VERIFY_CLIENT_SECRET=${IBM_VERIFY_CLIENT_SECRET}
IBM_VERIFY_TENANT_URL=${IBM_VERIFY_TENANT_URL}
IBM_VERIFY_REDIRECT_URI=${IBM_VERIFY_REDIRECT_URI}
IBM_VERIFY_SCOPES=${IBM_VERIFY_SCOPES}
SESSION_PASSWORD=${SESSION_PASSWORD}
AI_AGENT_API_URL=${AI_AGENT_API_URL}
EOF
echo "wrote web-app.env"

echo "Done. Generated: ai-agent.env, token-exchange.env, user-mcp.env, web-app.env"

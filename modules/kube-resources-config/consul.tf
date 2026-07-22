# =============================================================================
# consul-mcp-authz — discovery-side resources
# =============================================================================
#   consul_acl_policy.consul_mcp_authz  — read services across namespaces
#   consul_acl_token .consul_mcp_authz  — bound to the policy above
#   vault_kv_secret_v2.consul_mcp_authz_token
#                                       — seeds the token into the KV path the
#                                         API's vault-agent sidecar reads
#                                         (opa-policies/consul/mcp-authz-token).
# The companion Vault policy + JWT role that grant the API `read` on that KV
# path live in vault.tf (vault_policy.consul_mcp_authz, the JWT role).
# =============================================================================

resource "consul_acl_policy" "consul_mcp_authz" {
  name        = "consul-mcp-authz-read"
  description = "Read-only catalog access for consul-mcp-authz discovery"
  namespace   = "default"

  rules = <<-EOT
    # Services in the policy's home namespace.
    service_prefix "" {
      policy = "read"
    }

    # And in every other namespace — discovery surfaces workloads cluster-wide
    # via `/v1/catalog/services` and `/v1/catalog/service/<name>`.
    namespace_prefix "" {
      service_prefix "" {
        policy = "read"
      }
    }
  EOT
}

resource "consul_acl_token" "consul_mcp_authz" {
  description = "consul-mcp-authz discovery token (read-only catalog)"
  policies    = [consul_acl_policy.consul_mcp_authz.name]
  namespace   = "default"
  local       = false
}

# The Consul provider intentionally hides the token's SecretID on the resource
# (only the AccessorID is exposed). Read the SecretID via this data source so we
# can write it to Vault.
data "consul_acl_token_secret_id" "consul_mcp_authz" {
  accessor_id = consul_acl_token.consul_mcp_authz.accessor_id
}

# Seed the freshly minted Consul ACL token into the same KV mount that carries
# the OPA bundle. The API's vault-agent renders it to /vault/secrets/consul-token.
resource "vault_kv_secret_v2" "consul_mcp_authz_token" {
  mount = vault_mount.opa_policies.path
  name  = "consul/mcp-authz-token"

  data_json = jsonencode({
    token = data.consul_acl_token_secret_id.consul_mcp_authz.secret_id
  })
}

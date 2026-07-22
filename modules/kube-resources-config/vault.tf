# JWT auth method for in-cluster (EKS) workloads, validated via the cluster's
# public OIDC discovery endpoint (the same issuer IRSA uses). All role
# semantics (subjects, audiences, claim mappings) are unchanged.
resource "vault_jwt_auth_backend" "k8s" {
  description  = "JWT auth method for EKS workloads (validated via the cluster's public OIDC discovery endpoint)"
  type         = "jwt"
  path         = local.vault_jwt_auth_backend_path
  default_role = local.vault_jwt_auth_role_name

  bound_issuer       = local.k8s_sa_issuer
  oidc_discovery_url = local.k8s_sa_issuer
}

resource "vault_mount" "opa_policies" {
  description = "KV v2 secrets engine for OPA policy bundles"
  path        = local.opa_kv_mount_path
  type        = "kv"
  options = {
    version = "2"
  }
}

resource "vault_kv_secret_v2" "opa_bundle" {
  mount = vault_mount.opa_policies.path
  name  = local.opa_kv_secret_name

  data_json = jsonencode({
    "code_safety.rego"      = file("${path.module}/config/opa_policies/code_safety.rego")
    "patterns.rego"         = file("${path.module}/config/opa_policies/patterns.rego")
    "pii_filter.rego"       = file("${path.module}/config/opa_policies/pii_filter.rego")
    "prompt_injection.rego" = file("${path.module}/config/opa_policies/prompt_injection.rego")
  })
}

resource "vault_policy" "agent_identity" {
  name = local.vault_jwt_policy_name

  policy = <<-EOT
    path "identity/oidc/token/${local.vault_jwt_auth_role_name}" {
      capabilities = ["read"]
    }
  EOT
}

resource "vault_policy" "opa" {
  name = local.opa_policy_name

  policy = <<-EOT
    path "${local.opa_kv_mount_path}/data/${local.opa_kv_secret_name}" {
      capabilities = ["read"]
    }
  EOT
}

resource "vault_jwt_auth_backend_role" "agent" {
  backend         = vault_jwt_auth_backend.k8s.path
  role_name       = local.vault_jwt_auth_role_name
  role_type       = "jwt"
  bound_audiences = [local.k8s_sa_audience]

  claim_mappings = {
    "/kubernetes.io/namespace" = "namespace"
  }

  token_explicit_max_ttl  = 0
  token_period            = 1800
  token_policies          = ["default", vault_policy.agent_identity.name]
  token_type              = "service"
  user_claim              = "/kubernetes.io/pod/name"
  user_claim_json_pointer = true
}

resource "vault_jwt_auth_backend_role" "opa_server" {
  backend         = vault_jwt_auth_backend.k8s.path
  role_name       = local.opa_server_role_name
  role_type       = "jwt"
  bound_audiences = [local.k8s_sa_audience]
  bound_subject   = "system:serviceaccount:opa:opa-service"

  claim_mappings = {
    "/kubernetes.io/namespace" = "namespace"
  }

  token_explicit_max_ttl  = 0
  token_period            = 1800
  token_policies          = ["default", vault_policy.opa.name]
  token_type              = "service"
  user_claim              = "sub"
  user_claim_json_pointer = true
}

resource "vault_identity_oidc" "server" {
  issuer = var.vault_public_addr
}

resource "vault_identity_oidc_role" "agent" {
  name = local.vault_jwt_auth_role_name
  key  = "default"
  ttl  = 3600

  template = "{\"org\": \"${var.identity_claims.org}\", \"bu\": \"${var.identity_claims.bu}\", \"department\": \"${var.identity_claims.department}\", \"service_group\": \"${var.identity_claims.service_group}\", \"entity_id\": {{identity.entity.id}}, \"agent_id\": {{identity.entity.aliases.${vault_jwt_auth_backend.k8s.accessor}.name}}}"
}

resource "vault_policy" "opa_mcp_authz" {
  name = "opa-mcp-authz"

  policy = <<-EOT
    path "${local.opa_kv_mount_path}/data/mcp-authz/catalog" {
      capabilities = ["read"]
    }
  EOT
}

resource "vault_jwt_auth_backend_role" "opa_mcp_authz" {
  backend         = vault_jwt_auth_backend.k8s.path
  role_name       = "opa-mcp-authz"
  role_type       = "jwt"
  bound_audiences = [local.k8s_sa_audience]
  bound_subject   = "system:serviceaccount:default:opa-mcp-authz"

  claim_mappings = {
    "/kubernetes.io/namespace" = "namespace"
  }

  token_explicit_max_ttl  = 0
  token_period            = 1800
  token_policies          = ["default", vault_policy.opa_mcp_authz.name]
  token_type              = "service"
  user_claim              = "sub"
  user_claim_json_pointer = true
}

# ===== consul-mcp-authz =====
# Operator-facing API that writes the catalog. Needs create/read/update on the
# KV data path so it can replace the catalog, and read on the metadata path so
# it can surface the version history to clients.
resource "vault_policy" "consul_mcp_authz" {
  name = "consul-mcp-authz"

  policy = <<-EOT
    path "${local.opa_kv_mount_path}/data/mcp-authz/catalog" {
      capabilities = ["create", "read", "update"]
    }
    path "${local.opa_kv_mount_path}/metadata/mcp-authz/catalog" {
      capabilities = ["read"]
    }

    # Read-only access to the Consul ACL token used by the API's discovery
    # endpoints (seeded by consul.tf).
    path "${local.opa_kv_mount_path}/data/consul/mcp-authz-token" {
      capabilities = ["read"]
    }
  EOT
}

resource "vault_jwt_auth_backend_role" "consul_mcp_authz" {
  backend         = vault_jwt_auth_backend.k8s.path
  role_name       = "consul-mcp-authz"
  role_type       = "jwt"
  bound_audiences = [local.k8s_sa_audience]
  bound_subject   = "system:serviceaccount:default:consul-mcp-authz"

  claim_mappings = {
    "/kubernetes.io/namespace" = "namespace"
  }

  token_explicit_max_ttl  = 0
  token_period            = 1800
  token_policies          = ["default", vault_policy.consul_mcp_authz.name]
  token_type              = "service"
  user_claim              = "sub"
  user_claim_json_pointer = true
}

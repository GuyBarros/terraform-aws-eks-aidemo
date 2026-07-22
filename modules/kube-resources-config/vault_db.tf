resource "vault_mount" "database" {
  path        = local.user_mcp_db_mount_path
  type        = "database"
  description = "Database secrets engine for user-mcp dynamic Postgres credentials"
}

resource "vault_database_secret_backend_connection" "users_db" {
  backend       = vault_mount.database.path
  name          = local.user_mcp_db_conn_name
  allowed_roles = [local.user_mcp_read_db_role, local.user_mcp_write_db_role]

  postgresql {
    connection_url = local.users_db_connection_url
    username       = var.postgres_admin_username
    password       = var.postgres_admin_password
  }

  # Vault verifies the connection on create, so Postgres + the users DB must
  # already exist in-cluster. Vault resolves the in-cluster DNS at runtime.
}

resource "vault_database_secret_backend_role" "user_mcp_read" {
  backend     = vault_mount.database.path
  name        = local.user_mcp_read_db_role
  db_name     = vault_database_secret_backend_connection.users_db.name
  default_ttl = 3600
  max_ttl     = 86400

  creation_statements   = [local.user_mcp_read_creation_stmt]
  revocation_statements = [local.user_mcp_revocation_stmt]
}

resource "vault_database_secret_backend_role" "user_mcp_write" {
  backend     = vault_mount.database.path
  name        = local.user_mcp_write_db_role
  db_name     = vault_database_secret_backend_connection.users_db.name
  default_ttl = 3600
  max_ttl     = 86400

  creation_statements   = [local.user_mcp_write_creation_stmt]
  revocation_statements = [local.user_mcp_revocation_stmt]
}

resource "vault_jwt_auth_backend" "user_mcp" {
  description = "JWT auth method for user-mcp OBO tokens issued by IBM Verify"
  type        = "jwt"
  path        = local.user_mcp_jwt_auth_path

  # IBM Verify's OIDC issuer (and `iss` claim value) is the tenant base URL plus
  # `/oauth2`. Vault appends `/.well-known/openid-configuration` to
  # oidc_discovery_url itself, so do NOT include that suffix here.
  oidc_discovery_url = local.verify_oidc_issuer
  bound_issuer       = local.verify_oidc_issuer
}

resource "vault_policy" "user_mcp_db_read" {
  name = local.user_mcp_read_policy

  policy = <<-EOT
    path "${vault_mount.database.path}/creds/${local.user_mcp_read_db_role}" {
      capabilities = ["read"]
    }
  EOT
}

resource "vault_policy" "user_mcp_db_write" {
  name = local.user_mcp_write_policy

  policy = <<-EOT
    path "${vault_mount.database.path}/creds/${local.user_mcp_write_db_role}" {
      capabilities = ["read"]
    }
  EOT
}

# Glob match because IBM Verify emits `scope` as a space-separated string
# (e.g. "openid profile users.read"). bound_claims_type=glob lets us match
# tokens whose scope claim *contains* the required scope.
resource "vault_jwt_auth_backend_role" "user_mcp_read" {
  backend         = vault_jwt_auth_backend.user_mcp.path
  role_name       = local.user_mcp_read_jwt_role
  role_type       = "jwt"
  user_claim      = "preferred_username"
  bound_audiences = [local.user_mcp_audience]

  bound_claims_type = "glob"
  bound_claims = {
    scope = "*users.read*"
  }

  token_policies = [vault_policy.user_mcp_db_read.name]
  token_ttl      = 300
  token_max_ttl  = 900
  token_type     = "service"
}

resource "vault_jwt_auth_backend_role" "user_mcp_write" {
  backend         = vault_jwt_auth_backend.user_mcp.path
  role_name       = local.user_mcp_write_jwt_role
  role_type       = "jwt"
  user_claim      = "preferred_username"
  bound_audiences = [local.user_mcp_audience]

  bound_claims_type = "glob"
  bound_claims = {
    scope = "*users.write*"
  }

  token_policies = [vault_policy.user_mcp_db_write.name]
  token_ttl      = 300
  token_max_ttl  = 900
  token_type     = "service"
}

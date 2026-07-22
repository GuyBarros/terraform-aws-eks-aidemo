locals {
  # ---- Vault: k8s JWT auth backend + OPA policy bundle ----
  vault_jwt_auth_backend_path = "k8s_jwt"
  vault_jwt_auth_role_name    = "agent-role"
  vault_jwt_policy_name       = "agent-role-identity-policy"
  opa_kv_mount_path           = "opa-policies"
  opa_kv_secret_name          = "bundle"
  opa_policy_name             = "opa"
  opa_server_role_name        = "opa-server"

  # EKS sets the cluster's default service-account token issuer to this
  # AWS-hosted, publicly reachable OIDC endpoint (the same one IRSA uses).
  # Vault fetches its signing keys directly via OIDC discovery, so no
  # SSH/node access or manually-fetched signing key is needed.
  k8s_sa_issuer = var.k8s_oidc_issuer_url

  # The default-mounted SA token (/var/run/secrets/kubernetes.io/serviceaccount/
  # token) carries an `aud` of the cluster's own API audience, which is
  # decoupled from the (public, IRSA-facing) issuer URL above — it's the same
  # default audience `kubectl create token` uses when no --audience is given.
  k8s_sa_audience = "https://kubernetes.default.svc"

  # ---- Vault: user-mcp database secrets engine + IBM Verify JWT ----
  user_mcp_jwt_auth_path  = "jwt-user-mcp"
  user_mcp_db_mount_path  = "database"
  user_mcp_db_conn_name   = "users-db"
  user_mcp_read_db_role   = "user-mcp-read-role"
  user_mcp_write_db_role  = "user-mcp-write-role"
  user_mcp_read_jwt_role  = "user-mcp-read"
  user_mcp_write_jwt_role = "user-mcp-write"
  user_mcp_read_policy    = "user-mcp-db-read"
  user_mcp_write_policy   = "user-mcp-db-write"
  user_mcp_audience       = "user-mcp"

  # IBM Verify exposes OIDC discovery at {tenant}/oauth2/.well-known/...; the
  # issuer claim in its tokens is {tenant}/oauth2. var.verify_base_url is the
  # bare tenant URL.
  verify_oidc_issuer = "${trimsuffix(var.verify_base_url, "/")}/oauth2"

  # ---- Postgres (deployed inside minikube) ----
  postgres_namespace        = "default"
  postgres_app_label        = "postgres"
  postgres_service_name     = "postgres"
  postgres_statefulset_name = "postgres"
  postgres_secret_name      = "postgres-credentials"
  postgres_admin_user       = "postgres"
  postgres_admin_db         = "postgres"
  users_db_name             = "users"

  # Vault runs in the same cluster, so it reaches Postgres via the ClusterIP
  # service DNS (no AWS NLB, unlike the EKS variant).
  postgres_in_cluster_host = "${local.postgres_service_name}.${local.postgres_namespace}.svc.cluster.local"
  users_db_connection_url = format(
    "postgresql://{{username}}:{{password}}@%s:5432/%s?sslmode=disable",
    local.postgres_in_cluster_host,
    local.users_db_name,
  )

  user_mcp_read_creation_stmt = <<-SQL
    CREATE ROLE "{{name}}" WITH LOGIN PASSWORD '{{password}}' VALID UNTIL '{{expiration}}';
    GRANT CONNECT ON DATABASE ${local.users_db_name} TO "{{name}}";
    GRANT USAGE ON SCHEMA public TO "{{name}}";
    GRANT SELECT ON users TO "{{name}}";
  SQL

  user_mcp_write_creation_stmt = <<-SQL
    CREATE ROLE "{{name}}" WITH LOGIN PASSWORD '{{password}}' VALID UNTIL '{{expiration}}';
    GRANT CONNECT ON DATABASE ${local.users_db_name} TO "{{name}}";
    GRANT USAGE ON SCHEMA public TO "{{name}}";
    GRANT SELECT, INSERT, UPDATE, DELETE ON users TO "{{name}}";
    GRANT USAGE, SELECT ON SEQUENCE users_id_seq TO "{{name}}";
  SQL

  user_mcp_revocation_stmt = <<-SQL
    REVOKE ALL PRIVILEGES ON users FROM "{{name}}";
    REVOKE ALL PRIVILEGES ON SCHEMA public FROM "{{name}}";
    REVOKE CONNECT ON DATABASE ${local.users_db_name} FROM "{{name}}";
    DROP ROLE IF EXISTS "{{name}}";
  SQL

  # ---- users table schema + seed ----
  users_seed = jsondecode(file("${path.module}/users_seed.json"))

  users_table_ddl = <<-SQL
    CREATE TABLE IF NOT EXISTS users (
      id                 SERIAL PRIMARY KEY,
      first_name         TEXT NOT NULL,
      last_name          TEXT NOT NULL,
      ssn                TEXT NOT NULL,
      phone              TEXT NOT NULL,
      email              TEXT UNIQUE NOT NULL,
      credit_card_number TEXT NOT NULL,
      ip_address         TEXT NOT NULL
    );
  SQL

  users_seed_inserts = join("\n", [
    for u in local.users_seed :
    format(
      "INSERT INTO users (first_name, last_name, ssn, phone, email, credit_card_number, ip_address) VALUES ('%s', '%s', '%s', '%s', '%s', '%s', '%s') ON CONFLICT (email) DO NOTHING;",
      u.first_name, u.last_name, u.ssn, u.phone, u.email, u.credit_card_number, u.ip_address
    )
  ])

  users_schema_sql = "${local.users_table_ddl}\n${local.users_seed_inserts}\n"

  # Any change to the schema, seed data, or admin password re-runs the Postgres
  # provisioner (idempotent re-apply + re-seed).
  users_seed_sha = substr(sha256(join("|", [
    local.users_schema_sql,
    var.postgres_admin_password,
  ])), 0, 10)
}

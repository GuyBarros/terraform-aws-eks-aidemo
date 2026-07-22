output "consul_mcp_authz_policy" {
  description = "Name of the Consul ACL policy granting read-only catalog access for discovery"
  value       = consul_acl_policy.consul_mcp_authz.name
}

output "k8s_jwt_auth_path" {
  description = "Vault auth path for the minikube workload (k8s) JWT backend"
  value       = vault_jwt_auth_backend.k8s.path
}

output "opa_kv_mount" {
  description = "Vault KV v2 mount path holding the OPA policy bundle and MCP authz catalog"
  value       = vault_mount.opa_policies.path
}

output "postgres_in_cluster_host" {
  description = "In-cluster DNS name Vault uses to reach Postgres"
  value       = local.postgres_in_cluster_host
}

output "postgres_users_db" {
  description = "Postgres database holding the users table"
  value       = local.users_db_name
}

output "user_mcp_db_read_role" {
  description = "Vault database role issuing read-only Postgres credentials"
  value       = vault_database_secret_backend_role.user_mcp_read.name
}

output "user_mcp_db_write_role" {
  description = "Vault database role issuing read-write Postgres credentials"
  value       = vault_database_secret_backend_role.user_mcp_write.name
}

output "user_mcp_jwt_auth_path" {
  description = "Vault auth path for the IBM Verify (user-mcp) JWT backend"
  value       = vault_jwt_auth_backend.user_mcp.path
}

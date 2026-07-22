variable "deployment_id" {
  description = "Deployment identifier; used to locate the minikube SSH key under ./generated"
  type        = string
}

variable "identity_claims" {
  description = "Custom OIDC claims added to Vault-issued workload identity tokens"
  type = object({
    org           = string
    bu            = string
    department    = string
    service_group = string
  })
}

variable "postgres_admin_username" {
  description = "Username for the Postgres admin user that Vault uses to manage dynamic credentials. Demo default; rotate out-of-band in production."
  type        = string
  default     = "postgres"
}
variable "postgres_admin_password" {
  description = "Password for the Postgres admin user that Vault uses to manage dynamic credentials. Demo default; rotate out-of-band in production."
  type        = string
  default     = "vault_password_123"
  sensitive   = true
}

variable "vault_public_addr" {
  description = "Vault address (host:port, no scheme) used as the issuer for Vault-issued workload identity OIDC tokens"
  type        = string
}

variable "k8s_oidc_issuer_url" {
  description = "Public OIDC issuer URL for the EKS cluster's default service-account token issuer (module.eks.cluster_oidc_issuer_url), used by the k8s JWT auth backend to validate pod SA tokens"
  type        = string
}

variable "verify_base_url" {
  description = "IBM Verify base URL used as oidc_discovery_url and bound_issuer for the user-mcp JWT auth backend"
  type        = string
  default     = "https://verify-vault-demo.verify.ibm.com"
}



variable "consul_public_addr" {
  description = "Consul address (host:port, no scheme) used by the consul-mcp-authz sidecar for service discovery"
  type        = string
  default     = "consul.service.consul:8501"
}

variable "consul_bootstrap_acl_token" {
  description = "Consul bootstrap ACL token used by the consul-mcp-authz sidecar for service discovery"
  type        = string
}

variable "vault_root_token" {
  description = "Vault root token used by the consul-mcp-authz sidecar for service discovery"
  type        = string
}
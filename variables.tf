
variable "primary_region" {
  description = "AWS region"
  type        = string
  default     = "us-west-2"
}

variable "secondary_region" {
  description = "AWS region"
  type        = string
  default     = "eu-west-2"
}


variable "primary_cluster_name" {
  description = "Name of the primary EKS cluster"
  type        = string
  default     = "primary"
}

variable "secondary_cluster_name" {
  description = "Name of the secondary EKS cluster"
  type        = string
  default     = "secondary"
}

variable "cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
  default     = "vault"
}
variable "cluster_version" {
  description = "Kubernetes version"
  type        = string
  default     = "1.28"
}

variable "vault_namespace" {
  description = "Kubernetes namespace for Vault"
  type        = string
  default     = "vault"
}

variable "vault_license" {
  description = "Vault Enterprise license key"
  type        = string
  sensitive   = true
}

variable "vault_domain" {
  description = "Domain name for Vault (e.g., vault.example.com)"
  type        = string
  default     = "vault.local"
}

variable "vault_version" {
  description = "Version of Vault to deploy"
  type        = string
  default     = "1.21.1-ent"
}

variable "consul_license" {
  description = "Consul Enterprise license key"
  type        = string
  sensitive   = true
}

variable "consul_namespace" {
  description = "Kubernetes namespace for Consul"
  type        = string
  default     = "consul"
}

variable "public_key" {
  description = "The contents of the SSH public key to use for connecting to the cluster."
}

variable "is_hashicorp" {
  description = "Whether the AMI is from HashiCorp or Canonical"
  type        = bool
  default     = true
}

variable "vault_lb_addr" {
  description = "Vault load balancer address (https://hostname:8200) passed to consul-mcp-authz. Retrieve after base apply: kubectl get svc vault-ui -n vault -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'"
  type        = string
  default     = ""
}

variable "consul_lb_addr" {
  description = "Consul address used by consul-mcp-authz for service discovery"
  type        = string
  default     = "https://consul.service.consul:8501"
}

variable "ai_agent_governance_mode" {
  description = "Envoy governance filter applied to the ai-agent sidecar: lua | opa | opa-gov | wx-gov"
  type        = string
  default     = "opa-gov"

  validation {
    condition     = contains(["lua", "opa", "opa-gov", "wx-gov"], var.ai_agent_governance_mode)
    error_message = "Must be one of: lua, opa, opa-gov, wx-gov."
  }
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

variable "verify_base_url" {
  description = "IBM Verify base URL used by the user-mcp Vault JWT auth backend"
  type        = string
  default     = "https://verify-vault-demo.verify.ibm.com"
}

variable "postgres_admin_password" {
  description = "Password for the in-cluster Postgres admin user; consumed by the Vault DB engine and the postgresql provider"
  type        = string
  default     = "vault_password_123"
  sensitive   = true
}

variable "postgres_admin_username" {
  description = "Username for the in-cluster Postgres admin user; consumed by the Vault DB engine and the postgresql provider"
  type        = string
  default     = "postgres"
}

variable "consul_version" {
  description = "Version of Consul Enterprise to deploy (e.g. 1.19.2-ent)"
  type        = string
  default     = "1.19.2-ent"
}
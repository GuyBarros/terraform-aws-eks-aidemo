

module "primary" {
  # I'd have to remove all the provider from the modules, not today
  # for_each = toset(var.cluster_names)
  source = "./modules/base"
  #source = "github.com/GuyBarros/terraform-aws-eks-base"

  aws_region             = var.primary_region
  cluster_name           = var.primary_cluster_name
  cluster_version        = var.cluster_version
  vault_license          = var.vault_license
  vault_namespace        = var.vault_namespace
  vault_version          = var.vault_version
  consul_namespace       = var.consul_namespace
  consul_license         = var.consul_license
  consul_version         = var.consul_version
  public_key             = var.public_key
  deployment_id          = var.primary_cluster_name
  enable_k8sosquery      = true
  enable_kubequery       = true
  k8sosquery_values_path = "${path.module}/config/k8sosquery-values.yaml"
  kubequery_values_path  = "${path.module}/config/kubequery-values.yaml"

  postgres_password = var.postgres_admin_password
  postgres_username = var.postgres_admin_username

  is_hashicorp = true
}


provider "vault" {
  alias           = "eks"
  address         = module.primary.vault-ui
  token           = local.root_token
  skip_tls_verify = true
}

provider "consul" {
  alias          = "eks"
  address        = module.primary.consul-ui
  token          = module.primary.consul-bootstrap-acl-token
  insecure_https = true
  scheme         = "https"
}

provider "kubernetes" {
  alias                  = "eks"
  host                   = module.primary.cluster_endpoint
  cluster_ca_certificate = module.primary.cluster_ca_certificate

  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "aws"
    args        = ["eks", "get-token", "--cluster-name", module.primary.cluster_name, "--region", var.primary_region]
  }
}

module "kube_resources_config" {
  source = "./modules/kube-resources-config"
  providers = {
    vault      = vault.eks
    consul     = consul.eks
    kubernetes = kubernetes.eks
  }


  deployment_id              = var.primary_cluster_name
  vault_public_addr          = module.primary.vault-ui
  consul_public_addr         = module.primary.consul-ui
  consul_bootstrap_acl_token = module.primary.consul-bootstrap-acl-token
  vault_root_token           = module.primary.vault-root-token
  k8s_oidc_issuer_url        = module.primary.cluster_oidc_issuer_url
  identity_claims            = var.identity_claims
  verify_base_url            = var.verify_base_url
  postgres_admin_password    = var.postgres_admin_password
  postgres_admin_username    = var.postgres_admin_username


  depends_on = [module.primary]
}

# module "demo" {
#   source = "./modules/deploy-k8s"
#   providers = {
#     kubernetes = kubernetes.eks
#   }
# }


output "primary_region" {
  description = "AWS region of the primary vault cluster"
  value       = var.primary_region
}



output "primary_cluster_name" {
  description = "Kubernetes Cluster Name"
  value       = module.primary.cluster_name
}

output "primary_update_kubeconfig_command" {
  description = "Run this to add the primary EKS cluster to your local kubeconfig"
  value       = "aws eks update-kubeconfig --name ${module.primary.cluster_name} --region ${var.primary_region}"
}

output "primary_vault_ui_address" {
  description = "Vault Address"
  value       = module.primary.vault-ui
}

output "primary_consul_ui_address" {
  description = "Consul Address"
  value       = module.primary.consul-ui
}

output "primary_consul-bootstrap-acl-token" {
  value = module.primary.consul-bootstrap-acl-token
}

locals {
  raw_json_object = jsondecode(module.primary.vault-root-token)
  root_token      = lookup(local.raw_json_object, "root_token")

}


output "primary_vault-root-token" {
  value = local.root_token
}


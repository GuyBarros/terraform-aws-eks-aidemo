
# Outputs
output "cluster_arn" {
  description = "ARN for EKS cluster"
  value       = module.eks.cluster_arn
}

output "cluster_endpoint" {
  description = "Endpoint for EKS control plane"
  value       = module.eks.cluster_endpoint
}

output "cluster_name" {
  description = "Kubernetes Cluster Name"
  value       = module.eks.cluster_name
}

output "cluster_ca_certificate" {
  description = "Kubernetes Cluster CA Certificate"
  value       = base64decode(module.eks.cluster_certificate_authority_data)
}

output "cluster_oidc_issuer_url" {
  description = "Public OIDC issuer URL for the cluster's default service-account token issuer (AWS-hosted, used to validate pod SA tokens without needing in-cluster network reach)"
  value       = module.eks.cluster_oidc_issuer_url
}

# output "cluster_security_group_id" {
#   description = "Security group ID attached to the EKS cluster"
#   value       = module.eks.cluster_security_group_id
# }

output "region" {
  description = "AWS region"
  value       = var.aws_region
}


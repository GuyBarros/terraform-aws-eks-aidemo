data "kubernetes_resource" "vault-ui" {
  depends_on  = [helm_release.vault]
  api_version = "v1"
  kind        = "Service"

  metadata {
    name      = "vault-ui"
    namespace = "vault"
  }
}

output "vault-ui" {
  value = "https://${data.kubernetes_resource.vault-ui.object.status.loadBalancer.ingress[0].hostname}:8200"
}


resource "null_resource" "init_vault" {
  depends_on = [module.eks, helm_release.consul, helm_release.vault]
  provisioner "local-exec" {
    command = <<-EOT
    echo "Initializing updating kubeconfig for primary cluster ${var.cluster_name} in region ${var.aws_region}"
      aws eks update-kubeconfig --region ${var.aws_region} --name ${var.cluster_name}

    echo "Waiting for Vault pods to be ready in namespace ${var.vault_namespace}..."  
      sleep 5

    echo "Checking Vault pods in namespace ${var.vault_namespace}..."  
      kubectl get pods -n ${var.vault_namespace}

      echo "Initializing Vault (only once)..."
      kubectl exec -n vault vault-0 -c vault -- vault operator init \
        -recovery-shares=7 \
        -recovery-threshold=4 \
        -format=json > ${path.root}/primary-vault-cluster.json

      kubectl create secret generic vault-unseal-keys \
        --from-file=${path.root}/primary-vault-cluster.json \
        -n ${var.vault_namespace}  


    EOT
  }

  provisioner "local-exec" {
    when    = destroy
    command = <<-EOT
    "echo 'Cleaning up Vault init files...'"

    rm ${path.root}/primary-vault-cluster.json

    EOT
  }


}

data "kubernetes_resource" "vault-unseal-keys" {
  depends_on  = [null_resource.init_vault]
  api_version = "v1"
  kind        = "Secret"

  metadata {
    name      = "vault-unseal-keys"
    namespace = "vault"
  }
}

output "vault-root-token" {
  value = base64decode(data.kubernetes_resource.vault-unseal-keys.object.data["primary-vault-cluster.json"])
}

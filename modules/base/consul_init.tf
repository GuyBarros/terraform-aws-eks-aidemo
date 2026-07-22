

data "kubernetes_resource" "consul-ui" {
  depends_on  = [helm_release.consul]
  api_version = "v1"
  kind        = "Service"

  metadata {
    name      = "consul-ui"
    namespace = "consul"
  }
}

resource "null_resource" "init_consul" {
  depends_on = [module.eks, helm_release.consul, helm_release.vault]
  provisioner "local-exec" {
    command = <<-EOT
    echo "Initializing updating kubeconfig for primary cluster ${var.cluster_name} in region ${var.aws_region}"
      aws eks update-kubeconfig --region ${var.aws_region} --name ${var.cluster_name}


echo "Getting the Consul LoadBalancer address..."
DC1_CONSUL_HTTP_ADDR="https://"$(kubectl get svc consul-ui  -n consul -o json  | jq -r '.status.loadBalancer.ingress[0].hostname') && echo $DC1_CONSUL_HTTP_ADDR

echo "Getting the Consul bootstrap token..."    
DC1_CONSUL_HTTP_TOKEN=$(kubectl get secret -n consul consul-bootstrap-acl-token -o jsonpath="{.data.token}" | base64 --decode) && echo $DC1_CONSUL_HTTP_TOKEN


jq --null-input \
   --arg CONSUL_HTTP_ADDR "$DC1_CONSUL_HTTP_ADDR" \
   --arg CONSUL_HTTP_TOKEN "$DC1_CONSUL_HTTP_TOKEN" \
   '$ARGS.named' > primary-consul-cluster.json
    EOT
  }

  provisioner "local-exec" {
    when    = destroy
    command = <<-EOT
    "echo 'Cleaning up Consul init files...'"

    rm ${path.root}/primary-consul-cluster.json

    EOT
  }


}

output "consul-ui" {
  value = "https://${data.kubernetes_resource.consul-ui.object.status.loadBalancer.ingress[0].hostname}"
}


data "kubernetes_resource" "consul-master-token" {
  depends_on  = [helm_release.consul]
  api_version = "v1"
  kind        = "Secret"

  metadata {
    name      = "consul-bootstrap-acl-token"
    namespace = "consul"
  }
}

output "consul-bootstrap-acl-token" {
  value = base64decode(data.kubernetes_resource.consul-master-token.object.data.token)
}

# Create namespace for Consul
resource "kubernetes_namespace" "consul" {
  metadata {
    name = var.consul_namespace
  }

  depends_on = [module.eks]
}

# Kubernetes Secret for Consul CA certificate
resource "kubernetes_secret" "consul_ca_cert" {
  metadata {
    name      = "consul-ca-cert"
    namespace = var.consul_namespace
  }

  data = {
    "tls.crt" = tls_self_signed_cert.consul_ca.cert_pem
  }

  type = "Opaque"

  depends_on = [kubernetes_namespace.consul]
}

# Kubernetes Secret for Consul CA key
resource "kubernetes_secret" "consul_ca_key" {
  metadata {
    name      = "consul-ca-key"
    namespace = var.consul_namespace
  }

  data = {
    "tls.key" = tls_private_key.consul_ca.private_key_pem
  }

  type = "Opaque"

  depends_on = [kubernetes_namespace.consul]
}

# Gossip encryption key (32 random bytes, base64-encoded)
resource "random_id" "consul_gossip_key" {
  byte_length = 32
}

resource "kubernetes_secret" "consul_gossip_key" {
  metadata {
    name      = "consul-gossip-key"
    namespace = var.consul_namespace
  }

  data = {
    key = random_id.consul_gossip_key.b64_std
  }

  type = "Opaque"

  depends_on = [kubernetes_namespace.consul]
}

# Kubernetes Secret for Consul Enterprise License
resource "kubernetes_secret" "consul_license" {
  metadata {
    name      = "consul-enterprise-license"
    namespace = var.consul_namespace
  }

  data = {
    key = var.consul_license
  }

  type = "Opaque"

  depends_on = [kubernetes_namespace.consul]
}

# StorageClass for Consul (using EBS CSI)
resource "kubernetes_storage_class" "consul_ebs" {
  metadata {
    name = "consul-ebs-sc"
  }

  storage_provisioner    = "ebs.csi.aws.com"
  reclaim_policy         = "Retain"
  allow_volume_expansion = true
  volume_binding_mode    = "WaitForFirstConsumer"

  parameters = {
    type      = "gp3"
    encrypted = "true"
    fsType    = "ext4"
  }

  depends_on = [module.eks]
}

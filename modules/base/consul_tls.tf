
# TLS CA for Consul
resource "tls_private_key" "consul_ca" {
  algorithm = "RSA"
  rsa_bits  = 2048
}

resource "tls_self_signed_cert" "consul_ca" {
  private_key_pem = tls_private_key.consul_ca.private_key_pem

  subject {
    common_name  = "Consul CA"
    organization = "HashiCorp"
  }

  validity_period_hours = 87600 # 10 years
  is_ca_certificate     = true

  allowed_uses = [
    "cert_signing",
    "key_encipherment",
    "digital_signature",
    "crl_signing",
  ]
}

resource "tls_private_key" "consul" {
  algorithm = "RSA"
  rsa_bits  = 2048
}

resource "tls_cert_request" "consul" {
  private_key_pem = tls_private_key.consul.private_key_pem

  subject {
    common_name  = "server.${var.consul_datacenter}.${var.consul_domain}"
    organization = "HashiCorp"
  }

  dns_names = [
    "server.${var.consul_datacenter}.${var.consul_domain}",
    "consul-server",
    "consul-server.${var.consul_namespace}",
    "consul-server.${var.consul_namespace}.svc",
    "consul-server.${var.consul_namespace}.svc.cluster.local",
    "*.consul-server",
    "*.consul-server.${var.consul_namespace}",
    "*.consul-server.${var.consul_namespace}.svc",
    "*.consul-server.${var.consul_namespace}.svc.cluster.local",
    "consul.${var.consul_namespace}",
    "consul.${var.consul_namespace}.svc",
    "consul.${var.consul_namespace}.svc.cluster.local",
    "localhost",
    "*.elb.amazonaws.com",
  ]

  ip_addresses = ["127.0.0.1"]
}

resource "tls_locally_signed_cert" "consul" {
  cert_request_pem   = tls_cert_request.consul.cert_request_pem
  ca_private_key_pem = tls_private_key.consul_ca.private_key_pem
  ca_cert_pem        = tls_self_signed_cert.consul_ca.cert_pem

  validity_period_hours = 8760 # 1 year

  allowed_uses = [
    "key_encipherment",
    "digital_signature",
    "server_auth",
    "client_auth",
  ]
}

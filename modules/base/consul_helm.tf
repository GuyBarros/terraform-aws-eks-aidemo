
# Helm Release for Consul Enterprise
resource "helm_release" "consul" {
  name       = "consul"
  repository = "https://helm.releases.hashicorp.com"
  chart      = "consul"
  # Must track var.consul_version's major line - chart 1.5.3 bundles
  # consul-k8s-control-plane 1.5.3 / Envoy 1.25.11, built for the Consul 1.x
  # server line. Pointing it at a 2.x server image via global.image (as
  # var.consul_version = "2.0.2-ent" does) leaves the ACL-bootstrap job and
  # connect-inject control plane talking to a server they don't understand,
  # which hangs the server/job past helm_release's wait timeout instead of
  # failing cleanly.
  version   = "2.0.2"
  namespace = var.consul_namespace

  values = [
    yamlencode({
      global = {
        name       = "consul"
        datacenter = var.consul_datacenter
        domain     = var.consul_domain

        image = "hashicorp/consul-enterprise:${var.consul_version}"

        enterpriseLicense = {
          secretName = kubernetes_secret.consul_license.metadata[0].name
          secretKey  = "key"
        }

        tls = {
          enabled           = true
          enableAutoEncrypt = true
          caCert = {
            secretName = kubernetes_secret.consul_ca_cert.metadata[0].name
            secretKey  = "tls.crt"
          }
          caKey = {
            secretName = kubernetes_secret.consul_ca_key.metadata[0].name
            secretKey  = "tls.key"
          }
        }

        gossipEncryption = {
          autoGenerate = false
          secretName   = kubernetes_secret.consul_gossip_key.metadata[0].name
          secretKey    = "key"
        }

        acls = {
          manageSystemACLs = true
        }
      }

      server = {
        replicas        = 3
        bootstrapExpect = 3
        storage         = "10Gi"
        storageClass    = kubernetes_storage_class.consul_ebs.metadata[0].name

        resources = {
          requests = {
            memory = "256Mi"
            cpu    = "250m"
          }
          limits = {
            memory = "512Mi"
            cpu    = "500m"
          }
        }
      }

      connectInject = {
        enabled = true
        default = true
        transparentProxy = {
          defaultEnabled = true # Default
        }
        consulNamespaces = {
          consulDestinationNamespace = "default" # Ignored when mirroringK8S is true
          mirroringK8S               = true
        }
        apiGateway = {
          manageExternalCRDs = true
          # Configuration settings for the GatewayClass
          managedGatewayClass = {
            serviceType = "LoadBalancer"
          }


        }
        metrics = {
          defaultEnabled              = true
          defaultEnableMerging        = false
          defaultPrometheusScrapePort = 20200
          defaultPrometheusScrapePath = "/metrics"
          defaultMergedMetricsPort    = 20100
        }
      }

      ui = {
        enabled = true
        # Chart-managed LoadBalancer service, self-signed cert on 8501 -
        # same pattern as Vault's ui.serviceType (vault_helm.tf).
        service = {
          type = "LoadBalancer"
        }
      }
    })
  ]

  depends_on = [
    kubernetes_namespace.consul,
    kubernetes_secret.consul_license,
    kubernetes_secret.consul_ca_cert,
    kubernetes_secret.consul_ca_key,
    kubernetes_secret.consul_gossip_key,
    kubernetes_storage_class.consul_ebs,
    module.ebs_csi_irsa,
  ]
}

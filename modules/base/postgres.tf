# Copyright (c) HashiCorp, Inc.
# SPDX-License-Identifier: MPL-2.0

locals {
  users_seed = jsondecode(file("${path.module}/users_seed.json"))

  users_seed_sql_values = [
    for u in local.users_seed :
    "('${replace(u.first_name, "'", "''")}', '${replace(u.last_name, "'", "''")}', '${replace(u.ssn, "'", "''")}', '${replace(u.phone, "'", "''")}', '${replace(u.email, "'", "''")}', '${replace(u.credit_card_number, "'", "''")}', '${replace(u.ip_address, "'", "''")}')"
  ]

  postgres_init_sql = <<-SQL
    CREATE TABLE IF NOT EXISTS users (
      id                 SERIAL PRIMARY KEY,
      first_name         TEXT,
      last_name          TEXT,
      ssn                TEXT,
      phone              TEXT,
      email              TEXT,
      credit_card_number TEXT,
      ip_address         TEXT
    );

    INSERT INTO users (first_name, last_name, ssn, phone, email, credit_card_number, ip_address)
    VALUES
      ${join(",\n      ", local.users_seed_sql_values)};
  SQL
}

resource "kubernetes_config_map" "postgres_init" {
  metadata {
    name = "postgres-init-scripts"
  }

  data = {
    "init-users.sql" = local.postgres_init_sql
  }
}

resource "kubernetes_service_account" "postgres" {
  depends_on = [module.eks]
  metadata {
    name = "postgres"
  }
}

resource "kubernetes_deployment" "postgres" {
  depends_on = [module.eks]
  metadata {
    name = "postgres"
    labels = {
      app = "postgres"
    }
  }

  spec {
    replicas = 1
    selector {
      match_labels = {
        app = "postgres"
      }
    }

    template {
      metadata {
        labels = {
          service = "postgres"
          app     = "postgres"
        }

        # Consul Connect is mesh-wide opt-out (connectInject.default = true in
        # consul_helm.tf), so every pod gets an Envoy sidecar + transparent
        # proxy by default. Postgres is a plain backing store, not a meshed
        # service, and with ACL-managed default-deny intentions any meshed
        # client hitting it gets its connection reset by Envoy ("unexpected
        # EOF" mid-connection). Opt out so traffic to Postgres stays plain
        # TCP - Vault (vault_helm.tf) opts out the same way, so its DB
        # secrets engine connection here is unaffected either way.
        annotations = {
          "consul.hashicorp.com/connect-inject" = "false"
        }
      }

      spec {
        service_account_name = kubernetes_service_account.postgres.metadata[0].name

        container {
          image = "postgres"
          name  = "postgres"

          env {
            name  = "POSTGRES_DB"
            value = var.postgres_db_name
          }

          env {
            name  = "POSTGRES_USER"
            value = "postgres"
          }

          env {
            name  = "POSTGRES_PASSWORD"
            value = var.postgres_password
          }

          port {
            container_port = 5432
          }

          liveness_probe {
            exec {
              command = ["psql", "-w", "-U", "postgres", "-d", var.postgres_db_name, "-c", "SELECT 1"]
            }
            initial_delay_seconds = 15
            period_seconds        = 10
          }

          readiness_probe {
            exec {
              command = ["psql", "-w", "-U", "postgres", "-d", var.postgres_db_name, "-c", "SELECT 1"]
            }
            initial_delay_seconds = 5
            period_seconds        = 5
          }

          volume_mount {
            name       = "init-scripts"
            mount_path = "/docker-entrypoint-initdb.d"
          }
        }

        volume {
          name = "init-scripts"
          config_map {
            name = kubernetes_config_map.postgres_init.metadata[0].name
          }
        }
      }
    }
  }
}

resource "kubernetes_service" "postgres" {
  depends_on = [module.eks, kubernetes_deployment.postgres]
  metadata {
    name = "postgres"
    labels = {
      app = "postgres"
    }
  }

  spec {
    type = "ClusterIP"
    selector = {
      app = "postgres"
    }

    port {
      port        = 5432
      target_port = 5432
    }
  }
}
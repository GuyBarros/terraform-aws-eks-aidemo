locals {
  service_defaults_manifests = {
    for f in fileset(path.module, "service-defaults-*.yaml") :
    trimsuffix(f, ".yaml") => yamldecode(file("${path.module}/${f}"))
  }

  # service-intentions.yaml holds multiple ServiceIntentions documents
  # separated by "---". service-intentions-opa-gov.yaml is intentionally
  # excluded: its own header comment says the opa-gov-api entry was folded
  # into service-intentions.yaml, so applying both would define the same
  # ServiceIntentions object twice.
  service_intentions_docs = [
    for doc in split("---\n", file("${path.module}/service-intentions.yaml")) :
    yamldecode(doc) if trimspace(doc) != ""
  ]

  service_intentions_manifests = {
    for doc in local.service_intentions_docs :
    "${doc.metadata.namespace}-${doc.metadata.name}" => doc
  }
}

resource "kubernetes_manifest" "service_defaults" {
  for_each = local.service_defaults_manifests

  manifest = each.value
}

resource "kubernetes_manifest" "service_intentions" {
  for_each = local.service_intentions_manifests

  manifest = each.value
}

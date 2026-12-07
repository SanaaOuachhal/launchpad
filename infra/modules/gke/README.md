# GKE module

VPC-native regional cluster for LaunchPad. This module is a skeleton: `terraform validate` passes, and nothing here is applied from this repository.

## What it creates

- A custom VPC and a node subnet with secondary ranges for pods and services
- A regional GKE cluster with the default node pool removed
- A primary node pool on Container-Optimized OS, Workload Identity metadata, and Shielded nodes
- A Google service account for the catalog workload, bound with `roles/iam.workloadIdentityUser` to `catalog-prod/catalog-service`

## Workload Identity annotation

After a real apply, set this on the catalog chart (`serviceAccount.annotations`) using the `catalog_service_account_email` output:

```yaml
serviceAccount:
  annotations:
    iam.gke.io/gcp-service-account: lp-catalog@PROJECT_ID.iam.gserviceaccount.com
```

The External Secrets operator needs its own service account and `roles/secretmanager.secretAccessor` before `examples/cluster-secret-store.yaml` will resolve.

## Cost

`location` is a region. `node_count` is per zone. Leave `node_locations` empty and a `node_count` of 1 becomes one node in every zone of the region. The dev example pins a single zone for that reason. Spot VMs are off by default.

`deletion_protection` defaults to false so a lab cluster can be destroyed. Set it to true before any shared environment.

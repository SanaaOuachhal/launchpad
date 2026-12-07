# GKE environment

Root module for a dev GKE cluster. It calls `../modules/gke` and stores state in a GCS bucket. It is not applied in CI.

## Remote state

Create the bucket out of band (the state bucket cannot live in the same state it bootstraps), then:

```bash
cp backend.hcl.example backend.hcl
cp terraform.tfvars.example terraform.tfvars
# edit both files
terraform init -backend-config=backend.hcl
terraform plan
```

`backend.hcl.example`:

```hcl
bucket = "PROJECT_ID-launchpad-tfstate"
prefix = "gke/dev"
```

`make tf-validate` and the platform workflow run `terraform init -backend=false` so they never need the bucket or credentials.

## What you still do by hand

1. Enable `container.googleapis.com`, `compute.googleapis.com`, and `iam.googleapis.com`.
2. Choose a project and a billing account. Read the cost note in `../modules/gke/README.md` before `terraform apply`.
3. Point `gitops/bootstrap/root-prod.yaml` at this cluster only after the API server exists. Do not apply the prod root to the local kind cluster.
4. Install the Argo CD repo credential for the private Git remote. The kind profile rewrites that URL to a local git daemon; GKE will not.

## Helm on the cluster

The local profile installs Argo CD with the Helm provider. On GKE, install Argo CD the same way (Helm provider, or `helm upgrade --install`) and apply `gitops/bootstrap/appprojects.yaml` plus `gitops/bootstrap/root-prod.yaml`. The prod catalog chart enables an Argo Rollouts canary. Keep the rollouts Application in wave 0, which the prod kustomization already does.

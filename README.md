# LaunchPad

[![Terraform](https://img.shields.io/badge/Terraform-1.17-844FBA?logo=terraform&logoColor=white)](https://www.terraform.io)
[![Kubernetes](https://img.shields.io/badge/Kubernetes-1.37-326CE5?logo=kubernetes&logoColor=white)](https://kubernetes.io)
[![Argo CD](https://img.shields.io/badge/Argo_CD-3.6-EF7B4D?logo=argo&logoColor=white)](https://argo-cd.readthedocs.io)
[![Helm](https://img.shields.io/badge/Helm-3.22-0F1689?logo=helm&logoColor=white)](https://helm.sh)
[![Java](https://img.shields.io/badge/Java-17-ED8B00?logo=openjdk&logoColor=white)](https://openjdk.org)
[![Spring Boot](https://img.shields.io/badge/Spring_Boot-3.5-6DB33F?logo=springboot&logoColor=white)](https://spring.io/projects/spring-boot)
[![Kyverno](https://img.shields.io/badge/Kyverno-1.20-3B82F6)](https://kyverno.io)
[![Trivy](https://img.shields.io/badge/Trivy-image_scan-1904DA)](https://trivy.dev)
[![GKE](https://img.shields.io/badge/GKE-skeleton-4285F4?logo=googlecloud&logoColor=white)](https://cloud.google.com/kubernetes-engine)
[![GitHub Actions](https://img.shields.io/badge/GitHub_Actions-CI%2FCD-2088FF?logo=githubactions&logoColor=white)](https://docs.github.com/actions)

LaunchPad is a small GitOps platform. A commit builds a Spring Boot service, scans the image, and lets Argo CD roll that image onto Kubernetes. Dev follows `main`. Prod follows a pull request. Kyverno rejects a `latest` tag and any catalog pod that ships without CPU and memory limits.

This is the platform-engineering project in the portfolio of **Sanaa Ouachhal**, a software and DevOps engineer based in Casablanca (Java 17 OCP, Spring Boot and Spring Cloud, Google Cloud certified, DevOps internship).

The private repository is [https://origin.cursor.com/git/sanaa-ouachhal/launchpad.git](https://origin.cursor.com/git/sanaa-ouachhal/launchpad.git). Dev and prod Applications use that HTTPS remote. `make up` still serves this checkout from an in-cluster git daemon; see [Local and published remotes](#local-and-published-remotes). The catalog image name is `ghcr.io/sanaa-ouachhal/launchpad/catalog-service`. GitHub Actions rewrites it from `${{ github.repository }}` on the first push to `main`.

## Architecture

```mermaid
flowchart LR
  subgraph git [Git]
    Code[Spring Boot service]
    Chart[Helm chart and values]
    Env[dev and prod Applications]
    Pol[Kyverno policies]
  end
  subgraph ci [GitHub Actions]
    Build[test, image, Trivy]
    GHCR[(GHCR)]
    DevCommit[commit dev tag]
    ProdPR[prod promotion PR]
  end
  subgraph cluster [Kubernetes]
    Argo[Argo CD app-of-apps]
    Addons[ingress-nginx, cert-manager, metrics-server, Kyverno, Argo Rollouts, External Secrets]
    App[catalog-service]
  end
  Code --> Build --> GHCR
  Build --> DevCommit --> Chart
  Build --> ProdPR --> Chart
  Env --> Argo
  Chart --> Argo
  Pol --> Argo
  Argo --> Addons
  Argo --> App
  GHCR --> App
```

Locally, Terraform creates a kind cluster and installs Argo CD with the Helm provider. The GKE module in `infra/modules/gke` is the skeleton for a second cluster. It is not applied from here.

## GitOps flow

```mermaid
sequenceDiagram
  participant Dev as Developer
  participant Git as main
  participant CI as GitHub Actions
  participant Reg as GHCR
  participant Argo as Argo CD
  participant K8s as Cluster
  Dev->>Git: push catalog-service
  CI->>CI: Maven test, image build, Trivy
  CI->>Reg: push sha-xxxxxxxxxxxx
  CI->>Git: commit values-dev.yaml
  CI->>Git: open a PR for values-prod.yaml
  Argo->>Git: refresh catalog-dev
  Argo->>K8s: sync
  K8s->>Reg: pull the pinned tag
  Note over Git,Argo: prod stays put until the promotion PR is merged
  Git->>Argo: merge updates values-prod.yaml
  Argo->>K8s: sync catalog-prod through a canary
```

## Repository

```text
.
├── apps/catalog-service/          Spring Boot 3.5 service, Dockerfile, Helm chart
├── gitops/
│   ├── bootstrap/                 AppProjects, root-dev, root-prod, root-local
│   ├── envs/dev|prod/             app-of-apps, HTTPS remote
│   ├── overlays/local/            rewrites this repo's URLs to the git daemon
│   ├── platform/issuers/          self-signed ClusterIssuer
│   └── optional/                  kube-prometheus-stack, not installed by default
├── policies/kyverno/              ValidatingPolicies and kyverno test fixtures
├── examples/                      ExternalSecret store, SealedSecret, Let's Encrypt
├── infra/local/                   kind + Argo CD Helm release
├── infra/modules/gke/             VPC-native GKE module, not applied
├── infra/gke/                     environment root, GCS backend, not applied
└── .github/workflows/             platform checks, catalog build and promotion
```

Dev and prod are separate kustomizations and both point at the published HTTPS remote. `make up` applies `gitops/bootstrap/root-local.yaml` instead, which builds `gitops/overlays/local`. `root-prod.yaml` is for a second cluster. Applying dev and prod to the same kind cluster would fight over cluster-scoped add-ons such as ingress-nginx.

## Local and published remotes

Argo CD lists refs with go-git, which does not honor `git config url.insteadOf`. A local demo therefore cannot leave the HTTPS URL in the files Argo renders and expect the fetch to stay inside the cluster. The switch is a Kustomize overlay plus a Make variable.

| Command | Root application | What Argo CD reads |
| --- | --- | --- |
| `make up` | `gitops/bootstrap/root-local.yaml` | `gitops/overlays/local`, repo `git://git-server.git.svc.cluster.local/launchpad` |
| `make up LOCAL=0` | `gitops/bootstrap/root-dev.yaml` | `gitops/envs/dev`, repo `https://origin.cursor.com/git/sanaa-ouachhal/launchpad.git` |

`LOCAL` defaults to `1`. `REPO_URL` and `LOCAL_REPO_URL` in the Makefile are those two addresses. The overlay patches only the Applications that store this repo (`catalog-dev`, `kyverno-policies`, `cert-manager-issuers`). Ingress, cert-manager, Kyverno, and the other Helm charts keep their upstream chart URLs.

`make up` installs Argo CD with `kustomize.buildOptions: --load-restrictor LoadRestrictionsNone`, because the overlay reads `gitops/envs/dev` from outside its own directory. A cluster that only syncs `gitops/envs/dev` or `gitops/envs/prod` does not need that flag.

`LOCAL=0` needs a credential Argo CD can use against the private Origin remote. The AppProjects allow both the HTTPS remote and the git daemon, so either root can create the child Applications.

## Run it locally

You need Docker, kind v0.33, kubectl, Terraform 1.6+, Helm 3, tflint, kubeconform, the Kyverno CLI, Java 17+, and Make. `make verify` is the same set of checks as CI, minus the image push.

```bash
make verify    # fmt, validate, tflint, helm lint, kubeconform, kyverno test, Maven
make up        # kind, Argo CD, git server, dev app-of-apps
make ui        # http://localhost:9090  user admin, password from `make password`
make load-image
make down
```

`make up` applies the kind cluster before the Helm release. The Helm provider needs an API endpoint, and that endpoint does not exist until kind has finished.

After the dev Application is synced and `make load-image` has loaded `ghcr.io/sanaa-ouachhal/launchpad/catalog-service:0.1.0` into kind:

- API: [http://catalog.127.0.0.1.nip.io:8080/api/products](http://catalog.127.0.0.1.nip.io:8080/api/products)
- Health: [http://catalog.127.0.0.1.nip.io:8080/actuator/health](http://catalog.127.0.0.1.nip.io:8080/actuator/health)

Host port 8080 is the ingress NodePort. Host port 8443 is the HTTPS NodePort. The catalog chart does not request a certificate by default. `gitops/platform/issuers` installs a self-signed ClusterIssuer so cert-manager has something to issue. A Let's Encrypt issuer is in `examples/letsencrypt-issuer.yaml` and is not applied.

The image tag in git starts at `0.1.0`, which is not on GHCR. `make load-image` builds the multi-stage Dockerfile and runs `kind load`. Pull policy is `IfNotPresent`, so the node uses that image.

## Promotion

`.github/workflows/catalog.yml` runs on changes under `apps/catalog-service`, excluding the chart values so a tag bump does not rebuild the same commit.

On a pull request it tests, builds, and scans. On a push to `main` it also:

1. Pushes `ghcr.io/<owner>/<repo>/catalog-service:sha-<12 hex chars>` to GHCR.
2. Commits that repository and tag into `values-dev.yaml` with `[skip ci]`.
3. Opens a pull request that changes only `values-prod.yaml`.

Merging the promotion PR is the prod gate. `catalog-prod` has automated sync, so Argo CD applies the new tag and Argo Rollouts runs the canary: 20 percent, pause 60s, 50 percent, pause 60s, then 100 percent, with NGINX traffic routing between the stable Service and the canary Service. Dev stays on a normal Deployment so a laptop cluster does not need the Rollout CRD for the sample to come up. The controller is still installed.

Trivy fails the job on fixable HIGH and CRITICAL findings. Unfixed base-image CVEs do not fail the build. The report is the table log, not a SARIF upload, so a private repository without code scanning still goes green.

## Policy

Both rules are Kyverno `ValidatingPolicy` resources (CEL). They deny, and they only match namespaces whose name starts with `catalog-`, so ingress-nginx and Argo CD are not rejected for their own resource shapes.

| Policy | Denies |
| --- | --- |
| `disallow-latest-tag` | an image with no tag and no digest, or a tag of `latest`, including init containers |
| `require-resource-limits` | a container missing CPU or memory requests or limits |

`make policies` runs `kyverno test` against good pods, digest pins, `latest`, missing limits, a Deployment, and a kube-system pod that must be skipped.

## Workload chart

`apps/catalog-service` is a Java 17 / Spring Boot 3.5 API with an in-memory catalog, actuator probes, and Prometheus metrics. The image is a multi-stage Dockerfile (Temurin 17 JDK build, JRE runtime, uid 1001). Jib or a Cloud Native Buildpack can replace that Dockerfile without changing the GitOps contract, which is the repository and the tag.

The chart sets probes, a startup probe, requests and limits, a read-only root filesystem, a dropped capability set, a NetworkPolicy, and an optional HPA. Prod turns on the Rollout, the canary Service, a PodDisruptionBudget, and the HPA. Config comes from a ConfigMap (`CATALOG_CURRENCY`, `LOG_LEVEL`). Secrets are not committed.

- External Secrets is installed, and the chart renders an `ExternalSecret` only when `externalSecrets.enabled=true`. The ClusterSecretStore example is `examples/cluster-secret-store.yaml`.
- Sealed Secrets is the offline alternative. `examples/sealed-secret.yaml` shows the object shape. The ciphertext there is a placeholder and will not decrypt. Seal a real secret with `kubeseal` before applying it.

kube-prometheus-stack is written in `gitops/optional/kube-prometheus-stack.yaml` and is not part of either environment. Add it to the kustomization when you want Grafana. The catalog ServiceMonitor stays off until that stack, and its CRDs, exist.

## GKE

`infra/gke` is the cloud root. It uses a partial GCS backend (`backend "gcs" {}`) and `backend.hcl.example`. `terraform validate` runs with `-backend=false`, so CI does not need a bucket or credentials. The module builds a custom VPC, a VPC-native regional cluster, a shielded COS node pool, and a Workload Identity binding for `catalog-prod/catalog-service`.

Do not apply it from this repository as-is. A regional cluster charges for a node in every zone unless `node_locations` pins a single zone. The example tfvars pins `europe-west1-b`. Details and the service-account annotation are in [infra/gke/README.md](infra/gke/README.md) and [infra/modules/gke/README.md](infra/modules/gke/README.md).

## Screenshots

Argo CD on the local kind cluster after `make up`. All ten Applications are Healthy and Synced, including the catalog service, Kyverno and its policies, and the dev app-of-apps root.

![Argo CD applications, all synced and healthy](docs/images/argocd-applications.png)

A pipeline screenshot belongs here after `catalog` and `platform` run. The workflow files are in `.github/workflows`. They have not been executed on this private Origin repository.

## Roadmap

- Publish the repository and replace the placeholder GitHub URL if the name differs
- Apply the GKE module and point `root-prod.yaml` at that cluster
- Wire External Secrets to Secret Manager with a dedicated Workload Identity service account
- Turn on the ServiceMonitor next to kube-prometheus-stack
- Sign images with Cosign and verify them with a Kyverno or Ratify policy
- Move the service to Spring Boot 4 when the portfolio standard moves. 3.5.16 is the last 3.x open-source release and is what this service targets
- Add a database and a second service so the app-of-apps pattern has more than one workload

## What was verified

On the machine that built this repository:

- `terraform fmt`, `terraform validate` for `infra/local` and `infra/gke`. The GKE module was not applied.
- `tflint` with the Terraform recommended preset and the Google ruleset 0.41.0
- `helm lint` for the chart and for the dev and prod value files
- `kubeconform` 0.8.0, strict, against Kubernetes 1.32 schemas and the CRDs catalog (rendered chart, GitOps, examples, policies, git server)
- `kyverno test`: bad pods and Deployments are denied, and a kube-system pod is skipped
- `./mvnw verify`: 6 tests, 0 failures. The project targets Java 17 and was compiled with a newer JDK.
- `make up` on kind v0.33 (Kubernetes 1.37). Argo CD v3.6.4 synced the dev app-of-apps from the in-cluster git daemon. All ten Applications reported Healthy and Synced. The screenshot above is that UI. `make up` now selects that daemon through `gitops/overlays/local` (`LOCAL=1`). The committed dev and prod folders use the HTTPS remote. This follow-up did not rebuild the cluster.
- `make load-image` built the multi-stage Dockerfile and loaded it into kind. `http://catalog.127.0.0.1.nip.io:8080/api/products` returned the catalog JSON.

Not run here:

- GitHub Actions, including the Trivy scan and the GHCR push. The workflow files are in the repo. Trivy was not installed on this machine.
- `terraform apply` for GKE. That root uses a partial GCS backend and needs a project, a bucket, and an explicit apply.

This VM's Docker daemon was started without systemd, and its legacy iptables FORWARD policy dropped traffic from the kind bridge until a masquerade rule was added. kube-proxy's iptables mode also failed because the kernel rejected the statistic match, so kube-proxy was switched to nftables for the demo. A normal Docker Engine install does not need either step. `make up` does not encode them.

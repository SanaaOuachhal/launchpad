# LaunchPad — one-command local cluster and the checks CI runs.
.DEFAULT_GOAL := help
SHELL := /usr/bin/bash
.ONESHELL:
.SHELLFLAGS := -eu -o pipefail -c

ROOT := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
export KUBECONFIG ?= $(ROOT)/infra/local/.kube/config
export TF_IN_AUTOMATION := 1

CLUSTER ?= launchpad
IMAGE_REPO ?= ghcr.io/sanaa-ouachhal/launchpad/catalog-service
IMAGE_TAG ?= 0.1.0
IMAGE ?= $(IMAGE_REPO):$(IMAGE_TAG)
K8S_VERSION ?= 1.32.0
RENDER_DIR ?= $(ROOT)/rendered
# Published remote. LOCAL=1 (the default) syncs the in-cluster git daemon via
# gitops/overlays/local. LOCAL=0 syncs this HTTPS remote from gitops/envs/dev.
REPO_URL ?= https://origin.cursor.com/git/sanaa-ouachhal/launchpad.git
LOCAL_REPO_URL ?= git://git-server.git.svc.cluster.local/launchpad
LOCAL ?= 1

.PHONY: help verify platform-verify test fmt fmt-check tf-validate tflint helm-lint kubeconform policies up down load-image password ui

help:
	cd "$(ROOT)"
	cat <<'EOF'
	LaunchPad

	
	make verify          terraform, helm, kubeconform, Kyverno, Maven
	make platform-verify same checks without the Java build
	make test            catalog-service tests
	make up              kind, Argo CD, local git daemon, dev apps
	make up LOCAL=0      same cluster, but sync the published HTTPS remote
	make load-image      build the catalog image and load it into kind
	make password        print the Argo CD admin password
	make ui              port-forward the Argo CD UI to http://localhost:9090
	make down            destroy the kind cluster

	
	Dev ingress (after sync): http://catalog.127.0.0.1.nip.io:8080/api/products
	EOF

	
verify: platform-verify test

	
platform-verify: fmt-check tf-validate tflint helm-lint kubeconform policies

	
test:
	cd "$(ROOT)/apps/catalog-service"
	./mvnw -B verify

	
fmt:
	cd "$(ROOT)"
	terraform fmt -recursive

	
fmt-check:
	cd "$(ROOT)"
	terraform fmt -check -recursive

	
tf-validate:
	cd "$(ROOT)"
	terraform -chdir=infra/local init -backend=false -input=false
	terraform -chdir=infra/local validate
	terraform -chdir=infra/gke init -backend=false -input=false
	terraform -chdir=infra/gke validate

	
tflint:
	cd "$(ROOT)"
	tflint --init --config="$(ROOT)/.tflint.hcl"
	tflint --recursive --config="$(ROOT)/.tflint.hcl"

	
helm-lint:
	cd "$(ROOT)"
	helm lint apps/catalog-service/chart
	helm lint apps/catalog-service/chart -f apps/catalog-service/chart/values-dev.yaml
	helm lint apps/catalog-service/chart -f apps/catalog-service/chart/values-prod.yaml

	
kubeconform:
	cd "$(ROOT)"
	mkdir -p "$(RENDER_DIR)"
	helm template catalog-service apps/catalog-service/chart \
	--namespace catalog-dev \
	-f apps/catalog-service/chart/values-dev.yaml \
	> "$(RENDER_DIR)/catalog-dev.yaml"
	helm template catalog-service apps/catalog-service/chart \
	--namespace catalog-prod \
	-f apps/catalog-service/chart/values-prod.yaml \
	> "$(RENDER_DIR)/catalog-prod.yaml"
	helm template catalog-service apps/catalog-service/chart \
	--namespace catalog-prod \
	-f apps/catalog-service/chart/values-prod.yaml \
	--set externalSecrets.enabled=true \
	> "$(RENDER_DIR)/catalog-prod-secrets.yaml"
	kubeconform -strict -summary -kubernetes-version "$(K8S_VERSION)" \
	-schema-location default \
	-schema-location 'https://raw.githubusercontent.com/datreeio/CRDs-catalog/main/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json' \
	-ignore-filename-pattern 'kustomization\.yaml' \
	"$(RENDER_DIR)" gitops examples infra/local/git-server.yaml policies/kyverno/disallow-latest-tag.yaml policies/kyverno/require-resource-limits.yaml

	
policies:
	cd "$(ROOT)"
	kyverno test policies/kyverno/tests

	
up:
	cd "$(ROOT)"
	mkdir -p infra/local/.kube
	terraform -chdir=infra/local init -input=false
	# The Helm provider needs the API endpoint, which does not exist until kind
	# has created the cluster. Apply the cluster first, then Argo CD.
	terraform -chdir=infra/local apply -auto-approve -input=false -target=kind_cluster.this
	terraform -chdir=infra/local apply -auto-approve -input=false
	kubectl apply -f infra/local/git-server.yaml
	kubectl -n git rollout status deploy/git-server --timeout=180s
	kubectl -n argocd rollout status deploy/argocd-server --timeout=600s
	kubectl -n argocd rollout status deploy/argocd-repo-server --timeout=600s
	kubectl -n argocd rollout status statefulset/argocd-application-controller --timeout=600s
	kubectl apply -f gitops/bootstrap/appprojects.yaml
	if [ "$(LOCAL)" = "1" ]; then
	  echo "Argo CD source: $(LOCAL_REPO_URL) (gitops/overlays/local)"
	  kubectl apply -f gitops/bootstrap/root-local.yaml
	else
	  echo "Argo CD source: $(REPO_URL) (gitops/envs/dev)"
	  kubectl apply -f gitops/bootstrap/root-dev.yaml
	fi
	echo
	echo "Argo CD admin password:"
	$(MAKE) --no-print-directory password
	echo
	echo "UI: make ui    then open http://localhost:9090  (user: admin)"
	echo "Catalog image is not in the cluster until: make load-image"

	
down:
	cd "$(ROOT)"
	mkdir -p infra/local/.kube
	terraform -chdir=infra/local init -input=false
	terraform -chdir=infra/local destroy -auto-approve -input=false

	
load-image:
	cd "$(ROOT)"
	docker build -t "$(IMAGE)" apps/catalog-service
	kind load docker-image "$(IMAGE)" --name "$(CLUSTER)"
	kubectl -n catalog-dev delete pod -l app.kubernetes.io/name=catalog-service --ignore-not-found=true

	
password:
	cd "$(ROOT)"
	kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d
	echo

	
ui:
	cd "$(ROOT)"
	echo "Argo CD UI: http://localhost:9090   user admin"
	kubectl -n argocd port-forward svc/argocd-server 9090:80

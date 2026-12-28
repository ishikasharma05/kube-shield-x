# KubeShield X

KubeShield X is a local-first Kubernetes security baseline and regression lab. It helps Kubernetes learners and small teams deploy a hardened sample service, run selected security checks in CI, and inspect the results.

**What it promises:** a repeatable Kind demo and CI checks for selected secrets, Kubernetes/Helm/Dockerfile configuration risks, and critical image vulnerabilities.

**What it does not promise:** complete vulnerability detection, Kubernetes hardening for every workload, a compliance certification, or production security. It currently supports a local Kind cluster; cloud-provider deployment and runtime threat detection are not implemented.

## What is included

- A small FastAPI sample service with `/health` and `/version` endpoints.
- A Kind cluster configuration and Kubernetes namespace, quota, LimitRange, and service-account manifests.
- A Helm chart with a non-root container, read-only root filesystem, dropped Linux capabilities, resource limits, health probes, and a NetworkPolicy.
- GitHub Actions checks for application tests, Gitleaks, Checkov, and Trivy image scanning. The Trivy gate fails on **unfixed-excluded CRITICAL findings**; it is not a full vulnerability guarantee.
- An SPDX SBOM artifact and a keyless Cosign signature for images published from `main`.
- An optional Argo CD Application manifest.

## Requirements

For the local demo, install Docker, [Kind](https://kind.sigs.k8s.io/), [kubectl](https://kubernetes.io/docs/tasks/tools/), [Helm](https://helm.sh/docs/intro/install/), and `curl`. Ensure the Docker daemon is running. The setup script is intended for Bash on Linux or macOS.

## Run locally

```bash
git clone https://github.com/ishikasharma05/kube-shield-x.git
cd kube-shield-x
./scripts/kind-up.sh
```

The script creates the `kubeshield` Kind cluster if it does not already exist, applies the namespace/quota/service-account manifests, installs or upgrades the Helm release, waits for the deployment, and checks the health endpoint. It takes Helm ownership of existing same-named chart resources in the `app` namespace to support migration from the original manual setup; use it only in the dedicated KubeShield demo namespace.

Try the endpoints:

```bash
curl --fail http://localhost:8080/health
curl --fail http://localhost:8080/version
```

Expected health response:

```json
{"status":"ok"}
```

Remove the local cluster when finished:

```bash
kind delete cluster --name kubeshield
```

The chart uses a published image pinned by digest. If the image cannot be pulled, check that the GHCR package is public or authenticate Docker to `ghcr.io` before running the setup script.

## Checks and evidence

On pushes to `main` and pull requests, CI runs:

| Check | What it checks | Limit |
| --- | --- | --- |
| Pytest | Sample API behavior | Does not test a live Kubernetes cluster |
| Gitleaks | Credential-like content in repository history | Cannot guarantee that every secret is detected |
| Checkov | Selected Kubernetes, Helm, and Dockerfile configuration rules | Not a compliance certification |
| Trivy | Container image vulnerabilities | Blocks CRITICAL findings; ignores unfixed findings |
| Syft | SPDX JSON software bill of materials | Inventory, not proof of safety |
| Cosign | Signs the published image by digest | Signing proves provenance/integrity, not that the image is vulnerability-free |

The image scan report and SBOM are uploaded as workflow artifacts. A previous pull request that substituted an end-of-life Python base image was blocked by the Trivy gate: [regression CI run](https://github.com/ishikasharma05/kube-shield-x/actions/runs/45612353291). See [the regression notes](docs/security-reports/regression-test-1.md).

Run the API tests locally with:

```bash
python3 -m pip install -r app/security-api/requirements.txt httpx pytest
python3 -m pytest app/tests -v
```

Validate the Helm chart locally with:

```bash
helm lint helm/security-api
helm template security-api helm/security-api --namespace app
```

## Optional GitOps deployment

`gitops/applications/security-api.yaml` is an Argo CD Application pointing at this repository's `main` branch. To use it, first install Argo CD in a cluster, then apply the prerequisites and Application:

```bash
kubectl apply -f kubernetes/namespaces/namespaces.yaml
kubectl apply -f kubernetes/namespaces/app-limits.yaml
kubectl apply -f kubernetes/rbac/app-rbac.yaml
kubectl apply -f gitops/applications/security-api.yaml
```

This optional path is not part of the local Kind setup or currently smoke-tested in CI.

## Project status and next milestones

- **Working baseline:** local Kind configuration, sample API, Helm chart, selected CI security checks, image publication/signing, and an image-scan regression example.
- **Next:** validate Pod Security and NetworkPolicy behavior on a live Kind cluster, document/reproduce additional regression cases, and add an actionable report that explains findings and remediation.
- **Not implemented:** Falco/runtime detection, Kyverno policy enforcement, observability stack, incident simulations, and EKS support. These are ideas, not current capabilities.

Contributions are welcome. Choose and add a repository license before accepting contributions intended for reuse.

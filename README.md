# hello-cicd: End-to-End CI/CD Pipeline with GitHub Actions

[![CI](https://github.com/bosingva/cicd-homework/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/bosingva/cicd-homework/actions/workflows/ci.yml)
[![CD](https://github.com/bosingva/cicd-homework/actions/workflows/cd.yml/badge.svg?branch=main)](https://github.com/bosingva/cicd-homework/actions/workflows/cd.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

A small Flask REST API used to demonstrate a full CI/CD lifecycle: lint, test, containerize, scan, publish to GitHub Container Registry (GHCR), validate Kubernetes manifests and create a release.

| Endpoint | Response |
|---|---|
| `GET /` | `{"message": "Hello, CI/CD!"}` |
| `GET /health` | `{"status": "ok"}` |

## Architecture

```mermaid
flowchart LR
    dev[Developer] -->|push| develop[develop]
    develop -->|pull request| main[main]
    develop --> ci
    main --> ci
    main --> cd

    subgraph ci [CI]
        lint[flake8] --> test[pytest] --> build[Docker build] --> scan[Trivy] --> smoke[curl test]
    end

    subgraph cd [CD]
        push[Build and push] --> sbom[SBOM] --> dry[Dry-run and Helm chart] --> release[GitHub Release]
    end

    push --> ghcr[(GHCR)]
```

At runtime in Kubernetes: `client -> Service (port 80) -> 2 Pods (gunicorn, port 8080)`.

## Run locally

### Without Docker

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements-dev.txt
python -m app.main
```

In a second terminal:

```bash
curl http://localhost:8080/health
curl http://localhost:8080/
```

### With Docker

```bash
docker build -t hello-cicd:local .
docker run --rm -p 8080:8080 hello-cicd:local
```

## Tests and lint

```bash
pytest
flake8 app tests
```

Optional pre-commit hooks:

```bash
pip install pre-commit
pre-commit install
```

## How CI/CD works

### Branches

Work is done on `develop`. Changes reach `main` through a pull request that must pass the CI checks.

### CI (`.github/workflows/ci.yml`)

Runs on every push and pull request to `develop` and `main`.

1. **Checkout** the code.
2. **Set up Python** 3.11 and 3.12 (matrix) with pip caching.
3. **Install dependencies** from `requirements-dev.txt`.
4. **Lint** with flake8.
5. **Unit tests** with pytest; results are uploaded as artifacts.
6. **Build the Docker image** without pushing it.
7. **Trivy scan** for fixable HIGH and CRITICAL vulnerabilities. It only warns when the target branch is `develop` and fails the build when the target is `main`.
8. **Integration test:** start the container, call both endpoints and check it does not run as root.

### CD (`.github/workflows/cd.yml`)

Runs on push to `main` when `app/`, `k8s/`, `Dockerfile`, `.dockerignore` or `cd.yml` change, or manually.


1. **Build, scan and push:** the image is built, scanned with Trivy (fails on fixable HIGH/CRITICAL) and only then pushed to `ghcr.io/bosingva/cicd-homework` with tags `latest` and the git SHA. Login uses the built-in `GITHUB_TOKEN`.
2. **SBOM:** Syft generates a software bill of materials.
3. **Set image:** `kustomize edit set image` puts the SHA tag into the runner's copy of `k8s/kustomization.yaml`.
4. **Dry-run:** `kubectl apply --dry-run=client -k k8s/`. A temporary kind cluster provides the API server; nothing is deployed.
5. **Schema check** with kubeconform.
6. **Helm chart:** helmify generates a chart from the `kustomize build` output, which is linted, dry-run and uploaded as an artifact.
7. **Release:** creates `v0.1.<run number>` with auto-generated notes and the SBOM.

## Security

- Multi-stage build on `python:3.12-slim` with Debian security updates applied.
- The container runs as non-root (UID 10001).
- The Deployment drops all capabilities and uses a read-only root filesystem.
- Workflow permissions are limited per job.

## Known limitations and future improvements

- No real deployment, only dry-runs. Next step: deploy to EKS with Argo CD.
- Actions are pinned by tag, not by commit SHA.
- Versioning is based on the run number; `release-please` would give semantic versions.
- Images are not signed (Cosign).
- The Helm chart is generated on each run and is not published to a chart registry.
- A commit that changes only documentation or tests gets no image of its own.

## License

[MIT](LICENSE)

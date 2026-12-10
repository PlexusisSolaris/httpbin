# Container Image Hardening of httpbin
There are 18 total different container images built, each has its own Dockerfile:
```
dockerfiles/
├── system
│   ├── Dockerfile_alpine
│   ├── Dockerfile_bookworm
│   ├── Dockerfile_bookworm_slim
│   ├── Dockerfile_distroless
│   ├── Dockerfile_hardened_alpine
│   ├── Dockerfile_hardened_python
│   ├── Dockerfile_trixie
│   ├── Dockerfile_trixie_slim
│   └── Dockerfile_windows
└── venv
    ├── Dockerfile_alpine
    ├── Dockerfile_bookworm
    ├── Dockerfile_bookworm_slim
    ├── Dockerfile_distroless
    ├── Dockerfile_hardened_alpine
    ├── Dockerfile_hardened_python
    ├── Dockerfile_trixie
    ├── Dockerfile_trixie_slim
    └── Dockerfile_windows
```
Python version used is **3.15.2**, except distroless images which use version **3.13**.\
Build and release of these images are automated using Github Action Workflows CI defined in file `.github/workflows/build-and-release.yml`. The images are built, pushed to `ghcr.io` container registry.\
Images are signed using **github** and [**cosign**](https://docs.sigstore.dev/quickstart/quickstart-cosign/).\
SBOMs are generated using [**trivy**](https://trivy.dev/) and [**syft**](https://anchore.com/syft/). SBOMs are scanned using [**trivy**](https://trivy.dev/) and [**grype**](https://anchore.com/grype/). SBOMs are attestated to the individual images using **github** (trivy SBOM) and [**cosign**](https://docs.sigstore.dev/quickstart/quickstart-cosign/) (syft SBOM).
## Building images
You must have docker or some other alternative (podman) installed to build images. Use following command from repo root (if using Linux containers, if using Windows containers read below):
```
docker build -t <new image tag> -f <path to dockerfile> .

# For example:
docker build -t httpbin:system-alpine -f dockerfiles/venv/Dockerfile_alpine .
``` 
There are 2 windows images, you must switch to windows containers to build them. Their Dockerfiles are `dockerfiles/system/Dockerfile_windows` and `dockerfiles/venv/Dockerfile_windows`.
### Docker compose
To build, run and bind Linux containers application to ports `8081-8098` use following:
```
# Start
docker compose -f docker-compose.yml up --build -d
# Stop
docker compose -f docker-compose.yml down
```
To do the same to windows images and bind them to ports `8100-8101` (must use windows containers):
```
# Start
docker compose -f docker-compose-windows.yml up --build -d
# Stop
docker compose -f docker-compose-windows.yml down
```
# Container Image verification
To verify signatures and SBOM attestations of individual images use bash script `verify-attest.sh` (uses most recent workflow run). Prerequisites: [cosign](https://docs.sigstore.dev/cosign/system_config/installation/), [gh](https://cli.github.com/) and [jq](https://jqlang.org/download/). You will need to sign in to Github to run the script `gh auth login` (use flag `-w` to sign in via browser).\
To verify manually, use following (Github OIDC used):
```
# Cosign verify
REPO="PlexusisSolaris/httpbin" # Github repository
WORKFLOW_PATH=".github/workflows/template-build.yml" # Path to workflow file that has the attestation step
BRANCH_REF="refs/heads/docker-testing" # Reference to branch from which it was built
cosign verify --certificate-identity "https://github.com/$REPO/$WORKFLOW_PATH@$BRANCH_REF" --certificate-oidc-issuer "https://token.actions.githubusercontent.com" <image_name:image_version@image_digest>

# Cosign verify attestation
cosign verify-attestation --type spdx --certificate-oidc-issuer "https://token.actions.githubusercontent.com" --certificate-identity "https://github.com/$REPO/$WORKFLOW_PATH@$BRANCH_REF" <image_name:version@digest>

# Github verify image
gh attestation verify "oci://<image_name>@<image_digest>" --predicate-type "https://spdx.dev/Document/v2.3" -R $REPO

# Github verify attestation
gh attestation verify "oci://<image_name>@<image_digest>" --predicate-type "https://spdx.dev/Document/v2.3" -R $REPO --format json -q '.[].verificationResult.statement.predicate' > "verification-result-trivy.json"
```
# Original documentation:
# httpbin(1): HTTP Request & Response Service


A [Kenneth Reitz](http://kennethreitz.org/bitcoin) Project.

![ice cream](http://farm1.staticflickr.com/572/32514669683_4daf2ab7bc_k_d.jpg)

Run locally:
```sh
docker pull kennethreitz/httpbin
docker run -p 80:80 kennethreitz/httpbin
```

See http://httpbin.org for more information.

## Officially Deployed at:

- http://httpbin.org
- https://httpbin.org
- https://hub.docker.com/r/kennethreitz/httpbin/


## SEE ALSO

- http://requestb.in
- http://python-requests.org
- https://grpcb.in/

## Build Status

[![Build Status](https://travis-ci.org/requests/httpbin.svg?branch=master)](https://travis-ci.org/requests/httpbin)

trivy image httpbin:alpine -f table -o scan_alpine.trivy --debug --skip-files "**/*.spdx.json" --skip-files "**/*.cdx.json"
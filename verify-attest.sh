#!/bin/bash

set -euo pipefail

REQUIRED_COMMANDS=("gh" "cosign" "jq")

for cmd in "${REQUIRED_COMMANDS[@]}"; do
    if ! command -v "$cmd" &> /dev/null; then
        echo "ERROR: Required dependency '$cmd' is not installed or not in PATH." >&2
        exit 1
    fi
done

echo "All required dependencies are installed."
echo "Built on versions:"
echo "bash 5.3.9(1)-release"
echo "gh 2.106.1 (2026-12-03)"
echo "cosign v3.1.6"
echo "jq jq-1.8.1"

REPO="PlexusisSolaris/httpbin"
WORKFLOW_PATH=".github/workflows/template-build.yml"
BRANCH_REF="refs/heads/master"
WORKFLOW_NAME="CI-build-and-release"

CERT_IDENTITY="https://github.com/$REPO/$WORKFLOW_PATH@$BRANCH_REF"
CERT_OIDC_ISSUER="https://token.actions.githubusercontent.com"
PREDICATE_TYPE="https://spdx.dev/Document/v2.3"

gh repo set-default $REPO

RUN_ID=$(gh run list -w $WORKFLOW_NAME --json databaseId -q .[0].databaseId) # change 0 to some other index to get different run or hardcode run id

echo "Run ID: $RUN_ID"

gh run download $RUN_ID --dir artifacts/$RUN_ID --pattern "reports*"


verify_image() {
    local dir="$1"

    FULL_TAG=$(cat "$dir/image-full-tag.txt")
    TAG=$(cat "$dir/image-tag.txt")
    IMAGE_NAME="${TAG%%:*}"
    DIGEST=$(cat "$dir/image-digest.txt")

    echo "--------------------------------"
    echo "Verifying image cosign: $FULL_TAG"
    echo "--------------------------------"

    cosign verify \
        --certificate-identity "$CERT_IDENTITY" \
        --certificate-oidc-issuer "$CERT_OIDC_ISSUER" \
        "$FULL_TAG" || return 1

    cosign verify-attestation \
        --type spdx \
        --certificate-oidc-issuer "$CERT_OIDC_ISSUER" \
        --certificate-identity "$CERT_IDENTITY" \
        "$FULL_TAG" 2>/dev/null |
        sed -n '/^{/,$p' |
        jq -r '.payload' |
        base64 -d |
        jq -r .predicate > "$dir/verification-result-sbom-syft.json" || return 1

    if diff -q <(jq -S . "$dir/syft.sbom.spdx.json") \
               <(jq -S . "$dir/verification-result-sbom-syft.json"); then
        echo "Verification result matches SBOM syft"
    else
        echo "Verification result does not match SBOM syft"
        return 1
    fi

    echo "--------------------------------"
    echo "Verifying image gh: $IMAGE_NAME@$DIGEST"
    echo "--------------------------------"

    gh attestation verify \
        "oci://$IMAGE_NAME@$DIGEST" \
        --predicate-type "$PREDICATE_TYPE" \
        -R "$REPO" || return 1

    gh attestation verify \
        "oci://$IMAGE_NAME@$DIGEST" \
        --predicate-type "$PREDICATE_TYPE" \
        -R "$REPO" \
        --format json \
        -q '.[].verificationResult.statement.predicate' \
        > "$dir/verification-result-trivy.json" || return 1

    if diff -q <(jq -S . "$dir/trivy.sbom.spdx.json") \
               <(jq -S . "$dir/verification-result-trivy.json"); then
        echo "Verification result matches SBOM trivy"
    else
        echo "Verification result does not match SBOM trivy"
        return 1
    fi

    echo "--------------------------------"
}

# Run all verifications in parallel
pids=()

for dir in artifacts/"$RUN_ID"/*; do
    [[ -d "$dir" ]] || continue

    verify_image "$dir" &
    pids+=("$!")
done

# Wait for all processes and collect failures
failed=0

for pid in "${pids[@]}"; do
    if ! wait "$pid"; then
        failed=1
    fi
done

if (( failed )); then
    echo "One or more image verifications failed."
    exit 1
fi

echo "All image verifications passed."


#!/usr/bin/env bash

set -u

for port in {8100..8101}; do
    echo "========================================"
    echo "Testing port $port"
    echo "========================================"

    curl --fail --silent --show-error "http://localhost:${port}/get" || true
    echo

    curl --fail --silent --show-error -X POST \
        "http://localhost:${port}/post" \
        -d "test=data" || true
    echo

    curl --fail --silent --show-error "http://localhost:${port}/headers" || true
    echo

    curl --fail --silent --show-error "http://localhost:${port}/uuid" || true
    echo

    curl --fail --silent --show-error "http://localhost:${port}/delay/2" || true
    echo -e "\n"
done

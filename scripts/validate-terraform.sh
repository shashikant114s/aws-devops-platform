#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

echo "Checking Terraform version..."
terraform version

echo "Checking Terraform formatting..."
terraform fmt -check -recursive terraform

directories=(
    "terraform/bootstrap"
    "terraform/modules/vpc"
    "terraform/modules/ecr"
    "terraform/modules/eks"
    "terraform/modules/iam"
    "terraform/modules/secrets"
    "terraform/environments/production"
)

for directory in "${directories[@]}"; do
    echo
    echo "Validating: $directory"

    terraform -chdir="$directory" init \
        -backend=false \
        -input=false \
        -lockfile=readonly

    terraform -chdir="$directory" validate

    if [[ -d "$directory/tests" ]]; then
        echo "Running tests: $directory"
        terraform -chdir="$directory" test
    fi
done

echo
echo "Terraform validation and tests completed successfully."
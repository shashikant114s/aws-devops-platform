$ErrorActionPreference = "Stop"

$RootDirectory = Split-Path -Parent $PSScriptRoot

Set-Location $RootDirectory

function Invoke-Terraform {
    & terraform @args

    if ($LASTEXITCODE -ne 0) {
        throw "Terraform command failed with exit code $LASTEXITCODE"
    }
}

Invoke-Terraform version

Invoke-Terraform fmt -check -recursive terraform

$Directories = @(
    "terraform/bootstrap",
    "terraform/modules/vpc",
    "terraform/modules/ecr",
    "terraform/modules/eks",
    "terraform/modules/iam",
    "terraform/modules/secrets",
    "terraform/environments/production"
)

foreach ($Directory in $Directories) {
    Write-Host "`nValidating: $Directory"

    Invoke-Terraform "-chdir=$Directory" init `
        -backend=false `
        -input=false `
        -lockfile=readonly

    Invoke-Terraform "-chdir=$Directory" validate

    if (Test-Path "$Directory/tests") {
        Invoke-Terraform "-chdir=$Directory" test
    }
}

Write-Host "`nTerraform validation and tests completed successfully."
param(
    [string]$RootAws  = (Join-Path (Get-Location) "aws"),
    [string]$RootAzure = (Join-Path (Get-Location) "azure")
)

# Mirror user-visible variable names
$root_aws  = $RootAws
$root_azure = $RootAzure

function New-TextFile {
    param(
        [string]$Path,
        [string]$Content
    )
    $dir = Split-Path -Path $Path -Parent
    if (-not (Test-Path -Path $dir)) { New-Item -Path $dir -ItemType Directory -Force | Out-Null }
    if (-not (Test-Path -Path $Path)) {
        $Content | Set-Content -Path $Path -Encoding UTF8
    } else {
        # Skip overwriting existing files
    }
}

function Create-Scaffold {
    param([string]$Root)

    $isAws = $Root -match '(?i)\baws\b'
    $providerName = if ($isAws) { "aws" } else { "azurerm" }

    $versionsTf = @"
terraform {
  required_version = ">= 1.0.0"
  required_providers {
    ${providerName} = {
      source  = "hashicorp/${providerName}"
      version = "~> 4.0"
    }
  }
}
"@

    $providersTf = if ($isAws) {
@"
provider "aws" {
  region = var.region
  # consider using aliases for multiple regions/accounts
}
"@
    } else {
@"
provider "azurerm" {
  features = {}
  # configure authentication (ARM env vars / Managed Identity) outside VCS
}
"@
    }

    $backendTf = if ($isAws) {
@"
# Example S3 backend - DO NOT CHECK IN secrets
terraform {
  backend "s3" {
    bucket = "REPLACE_ME"
    key    = "terraform.tfstate"
    region = "us-east-1"
  }
}
"@
    } else {
@"
# Example azurerm backend - DO NOT CHECK IN secrets
terraform {
  backend "azurerm" {
    resource_group_name  = "REPLACE_ME"
    storage_account_name = "REPLACE_ME"
    container_name       = "tfstate"
    key                  = "terraform.tfstate"
  }
}
"@
    }

    $mainTf = @"
# Root module wiring
# Add top-level resources and module blocks here
"@

    $variablesTf = @"
variable "region" {
  description = "Cloud region"
  type        = string
  default     = "us-east-1"
}
"@

    $terraformTfvars = @"
# environment-specific values - DO NOT COMMIT secrets
region = "us-east-1"
"@

    $outputsTf = @"
# Root module outputs
output "example" {
  description = "Example output"
  value       = "placeholder"
}
"@

    $localsTf = @"
# Computed locals and helper expressions
locals {
  prefix = "example"
}
"@

    $dataTf = @"
# Data sources
"@

    $moduleMain = @"
# Reusable module: search
# Implement resources required by the search app here
"@

    $moduleVars = @"
variable "name" {
  description = "Name for resources"
  type        = string
}
"@

    $moduleOutputs = @"
output "name" {
  value = var.name
}
"@

    $exampleMain = @"
module "search" {
  source = "../../modules/search"
  name   = "example-search"
}
"@

    $files = @{
        "versions.tf" = $versionsTf
        "providers.tf" = $providersTf
        "backend.tf" = $backendTf
        "main.tf" = $mainTf
        "variables.tf" = $variablesTf
        "terraform.tfvars" = $terraformTfvars
        "outputs.tf" = $outputsTf
        "locals.tf" = $localsTf
        "data.tf" = $dataTf
        "modules/search/main.tf" = $moduleMain
        "modules/search/variables.tf" = $moduleVars
        "modules/search/outputs.tf" = $moduleOutputs
        "examples/simple/main.tf" = $exampleMain
    }

    foreach ($rel in $files.Keys) {
        $full = Join-Path -Path $Root -ChildPath $rel
        New-TextFile -Path $full -Content $files[$rel]
    }
}

# Create both scaffolds
Create-Scaffold -Root $root_aws
Create-Scaffold -Root $root_azure

echo "Created AWS Terraform scaffold under: $root_aws"
echo "Created Azure Terraform scaffold under: $root_azure"
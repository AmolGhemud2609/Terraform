// BasicSearch.tf
// Purpose: Example + documentation of a recommended file separation strategy for a Terraform project.
//
// Recommended layout (by purpose):
// - versions.tf     : terraform { required_version and required_providers }
// - providers.tf    : provider blocks and provider aliases
// - backend.tf      : terraform { backend "s3"/"azurerm"/... } (kept out of VCS if secrets involved)
// - main.tf         : high-level resources and root module wiring (module blocks, top-level resources)
// - variables.tf    : input variable declarations and descriptions
// - terraform.tfvars or env-specific *.tfvars : environment values (not committed to VCS for secrets)
// - outputs.tf      : outputs exported by the root module
// - locals.tf       : computed locals and helpers
// - data.tf         : data sources
// - modules/*       : reusable modules (each module has its own main.tf, variables.tf, outputs.tf)
// - examples/*      : example usages of modules
//
// Splitting by intent improves readability, reduces merge conflicts, and makes code review easier.
// Use workspaces or separate state per environment (prod/stage/dev) and tfvars files for env-specific values.
//
// Minimal example of "main" wiring and module usage. Move each block to the recommended file names above
// when your project grows.

terraform {
    required_version = ">= 1.0"
    required_providers {
        aws = {
            source  = "hashicorp/aws"
            version = "~> 4.0"
        }
    }
}

# Provider (normally in providers.tf)
provider "aws" {
    region = var.aws_region
}

# Locals (normally in locals.tf)
locals {
    project = "basic-search"
    env     = var.environment
    name    = "${local.project}-${local.env}"
}

# Example module invocation (move to main.tf)
module "search_app" {
    source = "./modules/search"    # implement as reusable module
    name   = local.name
    tags   = var.tags
}

# Input variables (normally in variables.tf)
variable "aws_region" {
    type        = string
    description = "AWS region to deploy to"
    default     = "us-east-1"
}

variable "environment" {
    type        = string
    description = "Deployment environment (dev/stage/prod)"
    default     = "dev"
}

variable "tags" {
    type        = map(string)
    description = "Common tags for resources"
    default     = {
        Owner = "platform-team"
        Cost  = "search"
    }
}

# Outputs (normally in outputs.tf)
output "search_app_endpoint" {
    description = "Public endpoint for the search application"
    value       = try(module.search_app.endpoint, "")
}

// Could you please explain the purpose of this Terraform file configuration and how it is structured?
#!/usr/bin/env bash
set -euo pipefail

root_aws="basic-search/Demo-aws"
root_azure="basic-search/Demo-azure"

# AWS scaffold (existing)
mkdir -p "$root_aws"/modules/search "$root_aws"/examples/simple

cat > "$root_aws/versions.tf" <<'EOF'
terraform {
    required_version = ">= 1.3"
    required_providers {
        aws = {
            source  = "hashicorp/aws"
            version = "~> 5.0"
        }
        random = {
            source  = "hashicorp/random"
            version = "~> 3.0"
        }
    }
}
EOF

cat > "$root_aws/providers.tf" <<'EOF'
provider "aws" {
    region  = var.aws_region
    profile = var.aws_profile
}
EOF

cat > "$root_aws/backend.tf" <<'EOF'
terraform {
    backend "s3" {
        bucket = "my-terraform-state-bucket-example"
        key    = "basic-search-demo/terraform.tfstate"
        region = var.aws_region
        # Note: move secrets/real bucket names out of VCS in production.
    }
}
EOF

cat > "$root_aws/main.tf" <<'EOF'
module "search" {
    source = "./modules/search"
    name   = local.name
    tags   = var.tags
}
EOF

cat > "$root_aws/variables.tf" <<'EOF'
variable "aws_region" {
    type    = string
    default = "us-west-2"
}

variable "aws_profile" {
    type    = string
    default = "default"
}

variable "environment" {
    type    = string
    default = "dev"
}

variable "tags" {
    type = map(string)
    default = {
        Owner   = "platform-team"
        Project = "basic-search-demo"
    }
}
EOF

cat > "$root_aws/terraform.tfvars" <<'EOF'
aws_region  = "us-west-2"
aws_profile = "default"
environment = "dev"
tags = {
    Owner   = "platform-team"
    Project = "basic-search-demo"
}
EOF

cat > "$root_aws/outputs.tf" <<'EOF'
output "search_website_endpoint" {
    description = "Website endpoint created by the search module (if available)"
    value       = try(module.search.website_endpoint, "")
}
EOF

cat > "$root_aws/locals.tf" <<'EOF'
locals {
    project = "basic-search-demo"
    env     = var.environment
    name    = "${local.project}-${local.env}"
}
EOF

cat > "$root_aws/data.tf" <<'EOF'
data "aws_caller_identity" "current" {}
EOF

cat > "$root_aws/modules/search/main.tf" <<'EOF'
resource "random_id" "suffix" {
    byte_length = 4
}

resource "aws_s3_bucket" "site" {
    bucket = "${var.name}-${random_id.suffix.hex}"
    acl    = "public-read"

    website {
        index_document = "index.html"
    }

    tags = var.tags
}

resource "aws_s3_bucket_object" "index" {
    bucket = aws_s3_bucket.site.id
    key    = "index.html"
    content = <<-HTML
        <html>
            <body>
                <h1>${var.name}</h1>
                <p>Environment: ${var.tags["Environment"] != null ? var.tags["Environment"] : "n/a"}</p>
            </body>
        </html>
    HTML
    content_type = "text/html"
    acl          = "public-read"
}
EOF

cat > "$root_aws/modules/search/variables.tf" <<'EOF'
variable "name" {
    type = string
}

variable "tags" {
    type    = map(string)
    default = {}
}
EOF

cat > "$root_aws/modules/search/outputs.tf" <<'EOF'
output "website_endpoint" {
    description = "S3 website endpoint"
    value       = aws_s3_bucket.site.website_endpoint
}
EOF

cat > "$root_aws/examples/simple/main.tf" <<'EOF'
module "demo_search" {
    source = "../../modules/search"
    name   = "example-demo"
    tags = {
        Owner       = "example"
        Environment = "demo"
    }
}
EOF

# Azure scaffold (new)
mkdir -p "$root_azure"/modules/search-azure "$root_azure"/examples/simple

cat > "$root_azure/versions.tf" <<'EOF'
terraform {
    required_version = ">= 1.3"
    required_providers {
        azurerm = {
            source  = "hashicorp/azurerm"
            version = "~> 3.0"
        }
        random = {
            source  = "hashicorp/random"
            version = "~> 3.0"
        }
    }
}
EOF

cat > "$root_azure/providers.tf" <<'EOF'
provider "azurerm" {
    features = {}
    # subscription_id can be set here or via environment (ARM_SUBSCRIPTION_ID)
    subscription_id = var.azure_subscription_id
}
EOF

cat > "$root_azure/backend.tf" <<'EOF'
terraform {
    backend "azurerm" {
        resource_group_name  = "my-terraform-state-rg"
        storage_account_name = "mytfstateaccount"
        container_name       = "tfstate"
        key                  = "basic-search-demo/terraform.tfstate"
        # Note: update backend values for your environment and avoid committing secrets.
    }
}
EOF

cat > "$root_azure/main.tf" <<'EOF'
module "search" {
    source = "./modules/search-azure"
    name   = local.name
    tags   = var.tags
}
EOF

cat > "$root_azure/variables.tf" <<'EOF'
variable "azure_location" {
    type    = string
    default = "eastus"
}

variable "azure_subscription_id" {
    type    = string
    default = ""
}

variable "environment" {
    type    = string
    default = "dev"
}

variable "tags" {
    type = map(string)
    default = {
        Owner   = "platform-team"
        Project = "basic-search-demo"
    }
}
EOF

cat > "$root_azure/terraform.tfvars" <<'EOF'
azure_location       = "eastus"
azure_subscription_id = ""
environment = "dev"
tags = {
    Owner   = "platform-team"
    Project = "basic-search-demo"
}
EOF

cat > "$root_azure/outputs.tf" <<'EOF'
output "search_website_endpoint" {
    description = "Website endpoint created by the Azure search module (if available)"
    value       = try(module.search.website_endpoint, "")
}
EOF

cat > "$root_azure/locals.tf" <<'EOF'
locals {
    project = "basic-search-demo"
    env     = var.environment
    name    = "${local.project}-${local.env}"
}
EOF

cat > "$root_azure/data.tf" <<'EOF'
data "azurerm_client_config" "current" {}
EOF

cat > "$root_azure/modules/search-azure/main.tf" <<'EOF'
resource "random_id" "suffix" {
    byte_length = 4
}

resource "azurerm_resource_group" "rg" {
    name     = "${var.name}-rg-${random_id.suffix.hex}"
    location = var.azure_location
    tags     = var.tags
}

resource "azurerm_storage_account" "sa" {
    name                     = substr(lower(regexreplace("${var.name}${random_id.suffix.hex}", "[^a-z0-9]", "")), 0, 24)
    resource_group_name      = azurerm_resource_group.rg.name
    location                 = azurerm_resource_group.rg.location
    account_tier             = "Standard"
    account_replication_type = "LRS"
    kind                     = "StorageV2"

    static_website {
        index_document = "index.html"
    }

    tags = var.tags
}

resource "azurerm_storage_blob" "index" {
    name                   = "index.html"
    storage_account_name   = azurerm_storage_account.sa.name
    storage_container_name = "$web"
    type                   = "Block"
    content                = <<-HTML
        <html>
            <body>
                <h1>${var.name}</h1>
                <p>Environment: ${var.tags["Environment"] != null ? var.tags["Environment"] : "n/a"}</p>
            </body>
        </html>
    HTML
    content_type = "text/html"
}
EOF

cat > "$root_azure/modules/search-azure/variables.tf" <<'EOF'
variable "name" {
    type = string
}

variable "tags" {
    type    = map(string)
    default = {}
}

variable "azure_location" {
    type    = string
}
EOF

cat > "$root_azure/modules/search-azure/outputs.tf" <<'EOF'
output "website_endpoint" {
    description = "Azure Storage static website endpoint"
    value       = azurerm_storage_account.sa.primary_web_endpoint
}
EOF

cat > "$root_azure/examples/simple/main.tf" <<'EOF'
module "demo_search_azure" {
    source = "../../modules/search-azure"
    name   = "example-demo"
    azure_location = "eastus"
    tags = {
        Owner       = "example"
        Environment = "demo"
    }
}
EOF

echo "Created AWS Terraform scaffold under: $root_aws"
echo "Created Azure Terraform scaffold under: $root_azure"
├── versions.tf         # terraform { required_version and required_providers }
├── providers.tf        # provider blocks and any provider aliases
├── backend.tf          # terraform { backend "s3"/"azurerm"/... } (keep out of VCS if secrets)
├── main.tf             # root module wiring: top-level resources and module blocks
├── variables.tf        # input variable declarations and descriptions
├── terraform.tfvars    # environment-specific values (do not commit secrets)
├── outputs.tf          # outputs exported by the root module
├── locals.tf           # computed locals and helper expressions
├── data.tf             # data sources
├── modules/
│   └── search/         # reusable module that implements the search app
│       ├── main.tf
│       ├── variables.tf
│       └── outputs.tf
└── examples/
    └── simple/
        └── main.tf     # example usage of the module and how to call it
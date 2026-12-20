# Terraform language ruleset using the recommended rule preset.
plugin "terraform" {
  enabled = true
  preset  = "recommended"
}

# AzureRM provider ruleset.
plugin "azurerm" {
  enabled = true
  version = "0.33.0"
  source  = "github.com/terraform-linters/tflint-ruleset-azurerm"
}

# Enforce snake_case names for resources, data sources, variables, outputs, locals, modules, and checks.
rule "terraform_naming_convention" {
  enabled = true
  format  = "snake_case"
}

# Require a description on every variable.
rule "terraform_documented_variables" {
  enabled = true
}

# Require a description on every output.
rule "terraform_documented_outputs" {
  enabled = true
}

# Require a type on every variable.
rule "terraform_typed_variables" {
  enabled = true
}

# Enforce the standard Terraform module file structure.
rule "terraform_standard_module_structure" {
  enabled = true
}

# this repo must be fully destroyable for short test deployments; prevent_destroy cannot be set per environment, and accidental Key Vault deletion is covered by soft delete plus purge protection in prod.
rule "azurerm_resources_missing_prevent_destroy" {
  enabled = false
}

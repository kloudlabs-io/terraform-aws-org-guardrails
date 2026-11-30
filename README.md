# terraform-aws-module-template

Template for KloudLabs Terraform modules for AWS.
It holds a placeholder module and the tooling every module repository shares.

## Start a new module

1. Create the repository from this template, named `terraform-aws-<name>` (the Terraform Registry convention)
   - Repositories and their `main` rulesets are managed in `kloudlabs-infra` (`stacks/github`)
2. Replace the placeholder in `main.tf`, `variables.tf` and `outputs.tf`
3. Update `examples/complete` and the tests in `tests/`
4. Rewrite this README down to the generated section: what the module sets up, and a usage example pinned to a release
5. Run `pre-commit install`, then `pre-commit run --all-files`
6. Merge, then tag the first release (`v1.0.0`)

## What's included

| Path                       | Purpose                                                                     |
| -------------------------- | --------------------------------------------------------------------------- |
| `.pre-commit-config.yaml`  | Formatting, validation, TFLint, terraform-docs, Trivy, gitleaks and linters |
| `.github/workflows/ci.yml` | Calls the shared `terraform-module.yml` workflow in `kloudlabs-io/.github`  |
| `.github/renovate.json5`   | Extends `kloudlabs-io/renovate-config`; also updates pre-commit hooks       |
| `.terraform-docs.yml`      | Generates the Requirements, Inputs and Outputs sections below               |
| `.tflint.hcl`              | All Terraform rules, plus the AWS ruleset                                   |
| `.trivyignore.yaml`        | Accepted Trivy findings, each with a reason                                 |
| `tests/`                   | `terraform test` files with a mocked AWS provider; no credentials needed    |
| `examples/complete/`       | A configuration that sets every input                                       |

CI runs the same pre-commit hooks as your local checkout, then `terraform test` and a Conventional Commits check on the PR title.
The required status check is `ci / checks`.

## Usage

```hcl
module "this" {
  source = "github.com/kloudlabs-io/terraform-aws-<name>?ref=v1.0.0"

  name = "example"
}
```

## Development

Hooks need Terraform, TFLint, terraform-docs, Trivy, gitleaks and Node.js installed locally; the other hooks install themselves.

```shell
pre-commit install
pre-commit run --all-files
terraform init && terraform test
```

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.5.0 |
| aws | >= 6.0 |

## Providers

| Name | Version |
| ---- | ------- |
| aws | >= 6.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [aws_caller_identity.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity) | data source |
| [aws_region.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/region) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| name | Name of this instance of the module. Prefixes the names of the resources it creates. | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| account\_id | ID of the AWS account the module is applied in. |
| name\_prefix | Prefix for the names of the resources this module creates. |
<!-- END_TF_DOCS -->

## License

[MIT](LICENSE)

# terraform-aws-org-guardrails

Terraform module for AWS Organizations guardrails: service control policies (SCPs) and centralized root access.
Apply it with the organization's management account credentials.

## What it sets up

| Resource                | Setting                                                                         |
| ----------------------- | ------------------------------------------------------------------------------- |
| `guardrails` SCP        | Deny leaving the organization                                                   |
|                         | Deny changing CloudTrail trails and GuardDuty detectors, except for admin roles |
|                         | Deny all root user actions, except what centralized root access tasks need      |
| `deny-all` SCP          | Deny every action; for accounts waiting to be closed. Optional                  |
| Centralized root access | `RootCredentialsManagement` and `RootSessions`. Optional, off by default        |

Each `guardrails` statement can be turned off, and `additional_policy_documents` adds your own statements to the same SCP.
That matters because each target takes at most 5 SCPs, `FullAWSAccess` included.
The module checks the policy stays under the 5,120-character SCP limit.

**The module doesn't attach the policies.**
The organization, its OUs and accounts, and the policy attachments stay in your own configuration; attach `guardrails_policy_id` and `deny_all_policy_id` there.
SCPs never apply to the management account.

## Things to know

- **SCPs apply to the root sessions of centralized root access too.**
  - A blanket deny of root breaks the root-task policies (deleting root credentials, unlocking S3 bucket and SQS queue policies)
  - So the root user statement is a `NotAction` that exempts `root_user_allowed_actions`
- **Exempt the role your account stacks run as from the audit logging deny**, or they can't manage CloudTrail and GuardDuty either
  - The default is `OrganizationAccountAccessRole`; set `audit_logging_admin_role_arns`
- **Centralized root access needs trusted access for IAM.** Include `iam.amazonaws.com` in your organization's `aws_service_access_principals` before turning it on

## Usage

```hcl
module "guardrails" {
  source = "github.com/kloudlabs-io/terraform-aws-org-guardrails?ref=v1.0.0"

  enable_centralized_root_access = true
}

resource "aws_organizations_policy_attachment" "guardrails" {
  for_each = {
    workloads = aws_organizations_organizational_unit.workloads.id
    security  = aws_organizations_organizational_unit.security.id
  }

  policy_id = module.guardrails.guardrails_policy_id
  target_id = each.value
}
```

Pin `ref` to a release tag.
See [`examples/complete`](examples/complete) for every input, including an extra statement.

## Development

Hooks need Terraform, TFLint, terraform-docs, Trivy, gitleaks and Node.js installed locally; the other hooks install themselves.

Tests in `tests/` plan with the real AWS provider and fake credentials: the module only reads data sources the provider computes locally, so they make no API calls and render the real SCP documents.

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
| [aws_iam_organizations_features.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_organizations_features) | resource |
| [aws_organizations_policy.deny_all](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/organizations_policy) | resource |
| [aws_organizations_policy.guardrails](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/organizations_policy) | resource |
| [aws_iam_policy_document.deny_all](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |
| [aws_iam_policy_document.guardrails](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |
| [aws_partition.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/partition) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| additional\_policy\_documents | IAM policy documents (JSON) whose statements are added to the guardrails SCP, ahead of the module's own. Statement IDs must be unique. | `list(string)` | `[]` | no |
| audit\_logging\_admin\_role\_arns | ARN patterns (`ArnNotLike`) of the roles that may still change CloudTrail and GuardDuty, such as the role your account stacks run as. | `list(string)` | ```[ "arn:aws:iam::*:role/OrganizationAccountAccessRole" ]``` | no |
| create\_deny\_all\_policy | Create a `deny-all` SCP, for an OU of accounts waiting to be closed. | `bool` | `true` | no |
| deny\_all\_policy\_name | Name of the deny-all SCP. | `string` | `"deny-all"` | no |
| deny\_audit\_logging\_changes | Deny stopping, deleting or changing CloudTrail trails and GuardDuty detectors, except for the roles in `audit_logging_admin_role_arns`. | `bool` | `true` | no |
| deny\_leave\_organization | Deny `organizations:LeaveOrganization`. | `bool` | `true` | no |
| deny\_root\_user | Deny everything to member accounts' root users, except `root_user_allowed_actions`. | `bool` | `true` | no |
| enable\_centralized\_root\_access | Turn on centralized root access (RootCredentialsManagement and RootSessions). The organization needs trusted access for IAM first: include "iam.amazonaws.com" in its aws\_service\_access\_principals. | `bool` | `false` | no |
| guardrails\_policy\_description | Description of the guardrails SCP. | `string` | `"Deny leaving the org, changing CloudTrail or GuardDuty, and root use"` | no |
| guardrails\_policy\_name | Name of the guardrails SCP. | `string` | `"guardrails"` | no |
| root\_user\_allowed\_actions | Actions the root user keeps. SCPs also apply to the root sessions of centralized root access, so the default is what its task policies (root-task/*) need: deleting root credentials and unlocking S3 bucket and SQS queue policies. With an empty list, those tasks fail. | `list(string)` | ```[ "iam:CreateLoginProfile", "iam:DeactivateMFADevice", "iam:DeleteAccessKey", "iam:DeleteLoginProfile", "iam:DeleteSigningCertificate", "iam:DeleteVirtualMFADevice", "iam:GetAccessKeyLastUsed", "iam:GetAccountSummary", "iam:GetLoginProfile", "iam:GetUser", "iam:ListAccessKeys", "iam:ListMFADevices", "iam:ListSigningCertificates", "s3:DeleteBucketPolicy", "s3:GetBucketPolicy", "s3:ListAllMyBuckets", "s3:PutBucketPolicy", "sqs:GetQueueAttributes", "sqs:GetQueueUrl", "sqs:ListQueues", "sqs:SetQueueAttributes" ]``` | no |
| tags | Tags for the policies. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| centralized\_root\_access\_features | Centralized root access features turned on. Empty unless `enable_centralized_root_access` is true. |
| deny\_all\_policy\_id | ID of the deny-all SCP. Null unless `create_deny_all_policy` is true. |
| guardrails\_policy\_arn | ARN of the guardrails SCP. |
| guardrails\_policy\_content | The guardrails SCP document, minified. |
| guardrails\_policy\_id | ID of the guardrails SCP, to attach to OUs or accounts. |
<!-- END_TF_DOCS -->

## License

[MIT](LICENSE)

# Guardrails for an existing organization, applied with the management
# account's credentials. Replace the values below with your own.

provider "aws" {
  region = "us-east-1"
}

module "guardrails" {
  source = "../.."

  guardrails_policy_name        = "guardrails"
  guardrails_policy_description = "Deny leaving the org, changing CloudTrail or GuardDuty, and root use"

  deny_leave_organization       = true
  deny_audit_logging_changes    = true
  audit_logging_admin_role_arns = ["arn:aws:iam::*:role/OrganizationAccountAccessRole"]
  deny_root_user                = true

  # A statement of your own, added to the same SCP
  additional_policy_documents = [data.aws_iam_policy_document.deny_regions.json]

  create_deny_all_policy = true
  deny_all_policy_name   = "deny-all"

  # Needs "iam.amazonaws.com" in the organization's
  # aws_service_access_principals
  enable_centralized_root_access = true

  tags = {}
}

# Example extra statement: deny anything outside two Regions, except global
# services
data "aws_iam_policy_document" "deny_regions" {
  statement {
    sid       = "DenyOtherRegions"
    effect    = "Deny"
    resources = ["*"]
    not_actions = [
      "iam:*",
      "organizations:*",
      "route53:*",
      "sts:*",
      "support:*",
    ]

    condition {
      test     = "StringNotEquals"
      variable = "aws:RequestedRegion"
      values   = ["eu-central-1", "us-east-1"]
    }
  }
}

# Attachments stay with the organization's own resources
resource "aws_organizations_policy_attachment" "guardrails" {
  policy_id = module.guardrails.guardrails_policy_id
  target_id = "ou-abcd-11111111"
}

# Service control policies (SCPs) and centralized root access for an AWS
# organization. Apply it with the management account's credentials.
#
# The module creates the policies but doesn't attach them: the organization,
# its OUs, accounts and policy attachments stay in the organization's own
# configuration. Attach `guardrails_policy_id` to OUs, and
# `deny_all_policy_id` to an OU of accounts waiting to be closed.
#
# SCPs never apply to the management account. Each target takes at most 5
# SCPs, FullAWSAccess included, so the guardrails share one policy.

data "aws_iam_policy_document" "guardrails" {
  source_policy_documents = var.additional_policy_documents

  dynamic "statement" {
    for_each = var.deny_leave_organization ? [true] : []

    content {
      sid       = "DenyLeaveOrganization"
      effect    = "Deny"
      actions   = ["organizations:LeaveOrganization"]
      resources = ["*"]
    }
  }

  # Stops anyone but the administration role from turning off or redirecting
  # the audit trail and threat detection
  dynamic "statement" {
    for_each = var.deny_audit_logging_changes ? [true] : []

    content {
      sid    = "DenyAuditLoggingChanges"
      effect = "Deny"
      actions = [
        "cloudtrail:DeleteTrail",
        "cloudtrail:PutEventSelectors",
        "cloudtrail:StopLogging",
        "cloudtrail:UpdateTrail",
        "guardduty:DeleteDetector",
        "guardduty:DisassociateFromAdministratorAccount",
        "guardduty:DisassociateFromMasterAccount",
        "guardduty:UpdateDetector",
      ]
      resources = ["*"]

      condition {
        test     = "ArnNotLike"
        variable = "aws:PrincipalArn"
        values   = var.audit_logging_admin_role_arns
      }
    }
  }

  # SCPs also apply to the root sessions of centralized root access, so the
  # actions its task policies (root-task/*) need stay allowed
  dynamic "statement" {
    for_each = var.deny_root_user ? [true] : []

    content {
      sid         = "DenyRootUser"
      effect      = "Deny"
      not_actions = var.root_user_allowed_actions
      resources   = ["*"]

      condition {
        test     = "ArnLike"
        variable = "aws:PrincipalArn"
        values   = ["arn:${data.aws_partition.this.partition}:iam::*:root"]
      }
    }
  }
}

data "aws_partition" "this" {}

resource "aws_organizations_policy" "guardrails" {
  name        = var.guardrails_policy_name
  description = var.guardrails_policy_description
  type        = "SERVICE_CONTROL_POLICY"
  content     = data.aws_iam_policy_document.guardrails.minified_json
  tags        = var.tags

  lifecycle {
    precondition {
      condition     = length(data.aws_iam_policy_document.guardrails.minified_json) <= 5120
      error_message = "The guardrails policy is over the 5,120-character SCP limit; move some statements to another policy."
    }
  }
}

# For accounts waiting to be closed: attach it to their OU
data "aws_iam_policy_document" "deny_all" {
  count = var.create_deny_all_policy ? 1 : 0

  statement {
    sid       = "DenyAll"
    effect    = "Deny"
    actions   = ["*"]
    resources = ["*"]
  }
}

resource "aws_organizations_policy" "deny_all" {
  count = var.create_deny_all_policy ? 1 : 0

  name        = var.deny_all_policy_name
  description = "Deny every action; for accounts waiting to be closed"
  type        = "SERVICE_CONTROL_POLICY"
  content     = data.aws_iam_policy_document.deny_all[0].minified_json
  tags        = var.tags
}

# Centralized root access: member accounts have no root credentials, and
# root-only tasks run as short root sessions from the management account.
# Needs trusted access for IAM: include "iam.amazonaws.com" in the
# organization's aws_service_access_principals.
resource "aws_iam_organizations_features" "this" {
  count = var.enable_centralized_root_access ? 1 : 0

  enabled_features = [
    "RootCredentialsManagement",
    "RootSessions",
  ]
}

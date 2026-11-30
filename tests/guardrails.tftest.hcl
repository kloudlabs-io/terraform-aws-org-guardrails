# Plan-only tests with the real AWS provider and fake credentials.
#
# The module only reads aws_iam_policy_document and aws_partition, which the
# provider computes locally, so a plan makes no API calls. Unlike a mocked
# provider, this renders the real SCP documents, which is what these tests
# check.

provider "aws" {
  region     = "us-east-1"
  access_key = "test"
  secret_key = "test"

  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_region_validation      = true
  skip_requesting_account_id  = true
}

run "defaults" {
  command = plan

  assert {
    condition = [for s in jsondecode(output.guardrails_policy_content).Statement : s.Sid] == [
      "DenyLeaveOrganization",
      "DenyAuditLoggingChanges",
      "DenyRootUser",
    ]
    error_message = "The guardrails SCP should have the three statements, in order."
  }

  assert {
    condition     = alltrue([for s in jsondecode(output.guardrails_policy_content).Statement : s.Effect == "Deny"])
    error_message = "Every guardrails statement should deny."
  }

  assert {
    condition = (
      jsondecode(output.guardrails_policy_content).Statement[1].Condition.ArnNotLike["aws:PrincipalArn"] ==
      "arn:aws:iam::*:role/OrganizationAccountAccessRole"
    )
    error_message = "Audit logging changes should stay allowed for OrganizationAccountAccessRole."
  }

  assert {
    condition = (
      contains(jsondecode(output.guardrails_policy_content).Statement[1].Action, "cloudtrail:StopLogging") &&
      contains(jsondecode(output.guardrails_policy_content).Statement[1].Action, "guardduty:DeleteDetector")
    )
    error_message = "Stopping CloudTrail and deleting the GuardDuty detector should be denied."
  }

  assert {
    condition = (
      jsondecode(output.guardrails_policy_content).Statement[2].Condition.ArnLike["aws:PrincipalArn"] == "arn:aws:iam::*:root" &&
      contains(jsondecode(output.guardrails_policy_content).Statement[2].NotAction, "iam:DeleteLoginProfile") &&
      contains(jsondecode(output.guardrails_policy_content).Statement[2].NotAction, "s3:DeleteBucketPolicy") &&
      contains(jsondecode(output.guardrails_policy_content).Statement[2].NotAction, "sqs:SetQueueAttributes")
    )
    error_message = "The root user deny should exempt the centralized root access task actions."
  }

  assert {
    condition     = length(output.guardrails_policy_content) <= 5120
    error_message = "The guardrails SCP should fit the 5,120-character limit."
  }

  assert {
    condition = (
      aws_organizations_policy.guardrails.name == "guardrails" &&
      aws_organizations_policy.guardrails.type == "SERVICE_CONTROL_POLICY"
    )
    error_message = "The guardrails policy should be an SCP named guardrails."
  }

  assert {
    condition = (
      aws_organizations_policy.deny_all[0].name == "deny-all" &&
      jsondecode(aws_organizations_policy.deny_all[0].content).Statement[0].Action == "*" &&
      jsondecode(aws_organizations_policy.deny_all[0].content).Statement[0].Effect == "Deny"
    )
    error_message = "A deny-all SCP should be created by default."
  }

  assert {
    condition     = length(aws_iam_organizations_features.this) == 0
    error_message = "Centralized root access should be off by default."
  }
}

run "toggles" {
  command = plan

  variables {
    deny_leave_organization        = false
    deny_root_user                 = false
    audit_logging_admin_role_arns  = ["arn:aws:iam::*:role/terraform", "arn:aws:iam::*:role/breakglass"]
    create_deny_all_policy         = false
    enable_centralized_root_access = true
  }

  assert {
    condition     = [for s in jsondecode(output.guardrails_policy_content).Statement : s.Sid] == ["DenyAuditLoggingChanges"]
    error_message = "Turning statements off should remove them from the SCP."
  }

  assert {
    condition = (
      toset(jsondecode(output.guardrails_policy_content).Statement[0].Condition.ArnNotLike["aws:PrincipalArn"]) ==
      toset(["arn:aws:iam::*:role/terraform", "arn:aws:iam::*:role/breakglass"])
    )
    error_message = "audit_logging_admin_role_arns should set the exempt roles."
  }

  assert {
    condition     = length(aws_organizations_policy.deny_all) == 0 && output.deny_all_policy_id == null
    error_message = "create_deny_all_policy = false should skip the deny-all SCP."
  }

  assert {
    condition     = aws_iam_organizations_features.this[0].enabled_features == toset(["RootCredentialsManagement", "RootSessions"])
    error_message = "Centralized root access should turn on both features."
  }
}

run "additional_policy_documents" {
  command = plan

  variables {
    additional_policy_documents = [
      jsonencode({
        Version = "2012-10-17"
        Statement = [{
          Sid      = "DenyOtherRegions"
          Effect   = "Deny"
          Action   = "ec2:*"
          Resource = "*"
          Condition = {
            StringNotEquals = { "aws:RequestedRegion" = ["eu-central-1"] }
          }
        }]
      }),
    ]
  }

  assert {
    condition = [for s in jsondecode(output.guardrails_policy_content).Statement : s.Sid] == [
      "DenyOtherRegions",
      "DenyLeaveOrganization",
      "DenyAuditLoggingChanges",
      "DenyRootUser",
    ]
    error_message = "Additional statements should come first, then the module's own."
  }
}

run "rejects_empty_admin_roles" {
  command = plan

  variables {
    audit_logging_admin_role_arns = []
  }

  expect_failures = [var.audit_logging_admin_role_arns]
}

run "rejects_empty_root_actions" {
  command = plan

  variables {
    root_user_allowed_actions = []
  }

  expect_failures = [var.root_user_allowed_actions]
}

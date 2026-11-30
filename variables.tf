variable "guardrails_policy_name" {
  description = "Name of the guardrails SCP."
  type        = string
  default     = "guardrails"
}

variable "guardrails_policy_description" {
  description = "Description of the guardrails SCP."
  type        = string
  default     = "Deny leaving the org, changing CloudTrail or GuardDuty, and root use"
}

variable "deny_leave_organization" {
  description = "Deny `organizations:LeaveOrganization`."
  type        = bool
  default     = true
}

variable "deny_audit_logging_changes" {
  description = "Deny stopping, deleting or changing CloudTrail trails and GuardDuty detectors, except for the roles in `audit_logging_admin_role_arns`."
  type        = bool
  default     = true
}

variable "audit_logging_admin_role_arns" {
  description = "ARN patterns (`ArnNotLike`) of the roles that may still change CloudTrail and GuardDuty, such as the role your account stacks run as."
  type        = list(string)
  default     = ["arn:aws:iam::*:role/OrganizationAccountAccessRole"]

  validation {
    condition     = length(var.audit_logging_admin_role_arns) > 0
    error_message = "Name at least one role, or the account stacks can't manage CloudTrail and GuardDuty either; turn the statement off with deny_audit_logging_changes instead."
  }
}

variable "deny_root_user" {
  description = "Deny everything to member accounts' root users, except `root_user_allowed_actions`."
  type        = bool
  default     = true
}

variable "root_user_allowed_actions" {
  description = <<-EOT
    Actions the root user keeps. SCPs also apply to the root sessions of
    centralized root access, so the default is what its task policies
    (root-task/*) need: deleting root credentials and unlocking S3 bucket and
    SQS queue policies. With an empty list, those tasks fail.
  EOT
  type        = list(string)
  default = [
    "iam:CreateLoginProfile",
    "iam:DeactivateMFADevice",
    "iam:DeleteAccessKey",
    "iam:DeleteLoginProfile",
    "iam:DeleteSigningCertificate",
    "iam:DeleteVirtualMFADevice",
    "iam:GetAccessKeyLastUsed",
    "iam:GetAccountSummary",
    "iam:GetLoginProfile",
    "iam:GetUser",
    "iam:ListAccessKeys",
    "iam:ListMFADevices",
    "iam:ListSigningCertificates",
    "s3:DeleteBucketPolicy",
    "s3:GetBucketPolicy",
    "s3:ListAllMyBuckets",
    "s3:PutBucketPolicy",
    "sqs:GetQueueAttributes",
    "sqs:GetQueueUrl",
    "sqs:ListQueues",
    "sqs:SetQueueAttributes",
  ]

  validation {
    condition     = length(var.root_user_allowed_actions) > 0
    error_message = "A NotAction statement needs at least one action; turn the statement off with deny_root_user instead."
  }
}

variable "additional_policy_documents" {
  description = "IAM policy documents (JSON) whose statements are added to the guardrails SCP, ahead of the module's own. Statement IDs must be unique."
  type        = list(string)
  default     = []
}

variable "create_deny_all_policy" {
  description = "Create a `deny-all` SCP, for an OU of accounts waiting to be closed."
  type        = bool
  default     = true
}

variable "deny_all_policy_name" {
  description = "Name of the deny-all SCP."
  type        = string
  default     = "deny-all"
}

variable "enable_centralized_root_access" {
  description = <<-EOT
    Turn on centralized root access (RootCredentialsManagement and
    RootSessions). The organization needs trusted access for IAM first:
    include "iam.amazonaws.com" in its aws_service_access_principals.
  EOT
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags for the policies."
  type        = map(string)
  default     = {}
}

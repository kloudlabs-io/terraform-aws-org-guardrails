output "guardrails_policy_id" {
  description = "ID of the guardrails SCP, to attach to OUs or accounts."
  value       = aws_organizations_policy.guardrails.id
}

output "guardrails_policy_arn" {
  description = "ARN of the guardrails SCP."
  value       = aws_organizations_policy.guardrails.arn
}

output "guardrails_policy_content" {
  description = "The guardrails SCP document, minified."
  value       = data.aws_iam_policy_document.guardrails.minified_json
}

output "deny_all_policy_id" {
  description = "ID of the deny-all SCP. Null unless `create_deny_all_policy` is true."
  value       = one(aws_organizations_policy.deny_all[*].id)
}

output "centralized_root_access_features" {
  description = "Centralized root access features turned on. Empty unless `enable_centralized_root_access` is true."
  value       = try(aws_iam_organizations_features.this[0].enabled_features, toset([]))
}

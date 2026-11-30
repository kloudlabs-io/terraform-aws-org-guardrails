output "account_id" {
  description = "ID of the AWS account the module is applied in."
  value       = data.aws_caller_identity.this.account_id
}

output "name_prefix" {
  description = "Prefix for the names of the resources this module creates."
  value       = local.name_prefix
}

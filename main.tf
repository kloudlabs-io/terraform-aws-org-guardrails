# Replace this placeholder with the module's resources. Keep the files split
# by concern (network.tf, iam.tf, ...) once the module grows.

data "aws_caller_identity" "this" {}

data "aws_region" "this" {}

locals {
  # Prefix for the names of the resources this module creates
  name_prefix = "${var.name}-${data.aws_region.this.region}"
}

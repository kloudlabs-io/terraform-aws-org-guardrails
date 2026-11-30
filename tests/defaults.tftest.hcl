# Plan-only tests against a mocked AWS provider: no credentials, no API calls.
# Run with `terraform init && terraform test`.

mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "111111111111"
    }
  }

  mock_data "aws_region" {
    defaults = {
      region = "eu-central-1"
    }
  }
}

variables {
  name = "example"
}

run "name_prefix_includes_region" {
  command = plan

  assert {
    condition     = output.name_prefix == "example-eu-central-1"
    error_message = "name_prefix should be <name>-<region>."
  }
}

run "rejects_invalid_name" {
  command = plan

  variables {
    name = "Not_Valid"
  }

  expect_failures = [var.name]
}

# Calls the module with every input set. Replace the values with your own.

provider "aws" {
  region = "eu-central-1"
}

module "this" {
  source = "../.."

  name = "example"
}

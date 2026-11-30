variable "name" {
  description = "Name of this instance of the module. Prefixes the names of the resources it creates."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{1,30}[a-z0-9]$", var.name))
    error_message = "Use 3 to 32 lowercase letters, digits and hyphens, starting and ending with a letter or digit."
  }
}

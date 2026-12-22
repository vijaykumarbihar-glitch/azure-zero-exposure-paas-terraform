variable "prefix" {
  type        = string
  description = "Globally unique alphanumeric prefix."
  default     = "entvijay"
}

variable "location" {
  type    = string
  default = "centralindia"
}

variable "tags" {
  type = map(string)
  default = {
    Environment = "Prod"
    Security    = "Zero-Public-Exposure"
    ManagedBy   = "Terraform"
  }
}
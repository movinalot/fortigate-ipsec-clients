variable "aws_region" {
  description = "AWS region for the client fleet and the Secrets Manager secret."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.aws_region))
    error_message = "aws_region must be a valid AWS region name."
  }
}

variable "client_count" {
  description = "Number of IPsec clients to deploy."
  type        = number
  default     = 250

  validation {
    condition     = var.client_count >= 1 && var.client_count <= 250 && floor(var.client_count) == var.client_count
    error_message = "client_count must be a whole number between 1 and 250."
  }
}

variable "instance_type" {
  description = "EC2 instance type for each client."
  type        = string
  default     = "t3.micro"
}

variable "gateway_address" {
  description = "Public IPv4 address or DNS name of the FortiGate."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9][A-Za-z0-9.-]*$", var.gateway_address))
    error_message = "gateway_address must be an IPv4 address or DNS name."
  }
}

variable "gateway_id" {
  description = "IKE identity presented by the FortiGate (prefix DNS identities with @)."
  type        = string

  validation {
    condition     = can(regex("^@?[A-Za-z0-9][A-Za-z0-9.-]*$", var.gateway_id))
    error_message = "gateway_id must be an IP address or DNS identity, optionally prefixed with @."
  }
}

variable "remote_cidr" {
  description = "IPv4 network behind the FortiGate to route through the tunnel."
  type        = string

  validation {
    condition     = can(cidrnetmask(var.remote_cidr))
    error_message = "remote_cidr must be an IPv4 CIDR."
  }
}

variable "client_id_prefix" {
  description = "IKE identity prefix; clients use @<prefix>-001 through @<prefix>-250."
  type        = string
  default     = "vpn-client"

  validation {
    condition     = can(regex("^[A-Za-z0-9][A-Za-z0-9._-]*$", var.client_id_prefix))
    error_message = "client_id_prefix may contain only letters, numbers, dots, underscores, and hyphens."
  }
}

variable "psk_secret_arn" {
  description = "ARN of an existing Secrets Manager secret containing the plaintext shared PSK."
  type        = string

  validation {
    condition     = can(regex("^arn:[a-z0-9-]+:secretsmanager:[a-z0-9-]+:[0-9]{12}:secret:[A-Za-z0-9/_+=.@-]+$", var.psk_secret_arn))
    error_message = "psk_secret_arn must be a Secrets Manager secret ARN."
  }
}

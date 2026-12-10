variable "rg_name" {
  description = "Name of the resource group."
  type        = string
}

variable "location" {
  description = "Azure region for the resources."
  type        = string
}

variable "vm_count" {
  description = "Number of VMs to create."
  type        = number
}

variable "vm_size" {
  description = "Size of the VMs."
  type        = string
}

variable "admin_username" {
  description = "Admin username for the VMs."
  type        = string
}

variable "admin_password" {
  description = "Admin password for the VMs."
  type        = string
  sensitive   = true
}

variable "vnet_cidr" {
  description = "CIDR block for the virtual network."
  type        = string
}

variable "subnet_cidr" {
  description = "CIDR block for the subnet."
  type        = string
}

variable "fortigate_ip" {
  description = "FortiGate public IP used as the IPsec peer."
  type        = string
}

variable "ipsec_psk" {
  description = "Pre-shared key for the IPsec connection."
  type        = string
  sensitive   = true
}

variable "remote_subnet" {
  description = "Remote traffic selector (FortiGate-side subnet); must match the FortiGate phase 2 selector."
  type        = string
}

variable "tags" {
  description = "Tags to apply to all resources."
  type        = map(string)
}

variable "azure_subscription_id" {
  description = "Azure subscription ID."
  type        = string
}

variable "azure_tenant_id" {
  description = "Azure tenant ID."
  type        = string
}

variable "azure_client_id" {
  description = "Azure client ID for service principal authentication."
  type        = string
}

variable "azure_client_secret" {
  description = "Azure client secret for service principal authentication."
  type        = string
  sensitive   = true
}


# FortiGate IPSEC Clients

This Terraform configuration deploys Linux VMs in Azure that act as IPsec
point-to-site/dialup FortiGate clients. It can create up to 250 VMs, although
Azure quotas and VM SKU availability may impose a lower limit.

## What it builds

The configuration creates:

- An Azure resource group and virtual network with one subnet.
- A network security group that allows SSH, IKE (UDP 500), IPsec NAT-T
  (UDP 4500), ESP, and ICMP.
- A Standard NAT gateway and public IP for outbound VM traffic.
- One Ubuntu 24.04 VM for each value in `vm_count`. VMs are named
  `vm01-client`, `vm02-client`, and so on.
- A network interface with IP forwarding enabled for each VM.
- StrongSwan and IPsec configuration on each VM through cloud-init.

Each VM initiates a StrongSwan IKEv2 tunnel to the supplied FortiGate public
IP. The local traffic selector is the VM's private IP address, and the remote
traffic selector is `remote_subnet`. The configuration uses EAP/MSCHAPv2 for
the local side and PSK authentication for the remote FortiGate side.

## Prerequisites

- Terraform 1.5 or later.
- An Azure subscription and a service principal with permission to create the
  resource group and networking, public IP, NAT gateway, and VM resources.
- An accessible FortiGate public IP and matching FortiGate IKEv2/IPsec
  configuration for the PSK and traffic selectors.
- Sufficient Azure vCPU quota for `vm_count` VMs of the selected `vm_size`.

## Create the input file

Copy the example and replace its values with settings for your environment:

```shell
cd azure-ipsec-point-to-site-clients
cp terraform.tfvars.example terraform.tfvars
```

The required inputs are defined in `terraform.tfvars.example`:

| Input | Description |
| --- | --- |
| `rg_name` | Name of the Azure resource group to create. |
| `location` | Azure region in which to deploy the resources. |
| `vm_count` | Number of Linux client VMs to create. The example creates 2. |
| `vm_size` | Azure VM SKU, such as `Standard_B2s`. |
| `admin_username` | Administrator username configured on every VM. |
| `admin_password` | Administrator password configured on every VM. |
| `vnet_cidr` | Address space for the client virtual network. |
| `subnet_cidr` | Address range for the client subnet. |
| `ipsec_psk` | PSK used by the StrongSwan configuration and the FortiGate tunnel. |
| `fortigate_ip` | Public IP address or addressable host name of the FortiGate peer. |
| `remote_subnet` | FortiGate-side subnet used as the IPsec phase 2 traffic selector. It must match the FortiGate side. |
| `tags` | Azure tags to apply to resources in the resource group. |
| `azure_subscription_id` | Azure subscription in which to deploy resources. |
| `azure_tenant_id` | Microsoft Entra tenant ID for the service principal. |
| `azure_client_id` | Service principal application (client) ID. |
| `azure_client_secret` | Service principal client secret. |

Keep `terraform.tfvars`, especially the password, PSK, and client secret, out
of source control. The repository's `.gitignore` should exclude it.

## Deploy

Initialize Terraform and review the deployment before applying it:

```shell
terraform init
terraform plan
terraform apply
```

Destroy the resources when they are no longer needed:

```shell
terraform destroy
```

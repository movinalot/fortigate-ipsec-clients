# fortigate-ipsec-clients

Deploy 1–250 Ubuntu EC2 instances as strongSwan IKEv2 dialup clients of an
existing FortiGate. The default is 250. This creates a dedicated AWS VPC,
public subnet, internet gateway, outbound-only security group, and an IAM
instance profile. Clients initiate their own tunnels; no inbound SSH is opened.

## Prerequisites

- Terraform 1.5 or later, AWS credentials permitted to create the resources,
  and sufficient EC2 vCPU and public IPv4 quotas in the selected region. Public
  IPv4 addresses and running instances incur charges.
- An existing FortiGate reachable over the internet and configured for IKEv2
  dialup with a shared PSK, config-mode IPv4 address pool of at least as many
  addresses as clients, and matching phase 1 `aes256-sha256` / DH group 14 and
  phase 2 `aes256-sha256` proposals (no phase 2 PFS). Allow UDP 500 and 4500
  through intervening firewalls. Configure selectors, firewall policies and
  return routing to permit traffic between the address pool and `remote_cidr`.
  The remote network and VPN pool must not overlap the client VPC
  (`10.240.0.0/16`).
- Configure the FortiGate to accept the clients' distinct FQDN IKE identities
  (`vpn-client-001` through `vpn-client-250` by default) with the shared PSK.
  `gateway_id` must match the identity the FortiGate actually presents: use
  `@vpn.example.com` for an FQDN identity or the IP address for an IP identity.
- An existing AWS Secrets Manager secret in the same region containing the
  **plaintext**, nonempty PSK as its secret string, without control characters.
  Use the AWS-managed Secrets Manager encryption key; a customer-managed KMS
  key additionally requires a key policy and IAM `kms:Decrypt` permission.

## Deploy

Create a secret separately (do not put the PSK in Terraform variables), then
create a local `terraform.tfvars`, for example:

```hcl
aws_region      = "us-east-1"
client_count    = 250
gateway_address = "vpn.example.com"
gateway_id      = "@vpn.example.com"
remote_cidr     = "192.168.10.0/24"
psk_secret_arn  = "arn:aws:secretsmanager:us-east-1:123456789012:secret:ipsec-example-AbCdEf"
```

```sh
terraform init
terraform plan
terraform apply
terraform output instance_ids
terraform output public_ips
```

Use `client_count` to start with a smaller fleet. `instance_type` defaults to
`t3.micro`; `client_id_prefix` defaults to `vpn-client`. The subnet supports
250 instances, but account quotas may need to be increased first. The client
uses the FortiGate-assigned virtual address for traffic to `remote_cidr`.
Choosing `0.0.0.0/0` routes all IPv4 traffic through the tunnel and can disrupt
access to AWS services.

## Operations and security

The secret value is fetched during initial instance bootstrap, not stored in
Terraform state or EC2 user data. The shared PSK is stored in `/etc/ipsec.secrets` with
root-only permissions; compromise of one client exposes the fleet PSK. Use
dedicated test credentials and protect Terraform state, the secret, and EC2
instance roles. The instance role can read only the specified secret and has
the AWS Systems Manager managed-instance policy. The Ubuntu AMI includes the
SSM agent, allowing Session Manager access without opening inbound ports.

Use Session Manager to inspect `sudo ipsec statusall` and
`sudo cat /var/log/cloud-init-output.log` on a client. Bootstrapping needs
outbound internet access for Ubuntu packages, Secrets Manager and Systems
Manager. If bootstrap fails, correct the cause and run
`sudo /usr/local/sbin/configure-ipsec-client` on the instance. PSK rotation
requires coordinating with the FortiGate and rerunning that command on each
client (or replacing the instances). Changes to user data replace instances.

Run `terraform destroy` when finished. This removes the fleet and its AWS
network, but not the existing FortiGate or Secrets Manager secret.

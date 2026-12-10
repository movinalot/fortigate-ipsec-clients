mock_provider "aws" {
  override_data {
    target = data.aws_availability_zones.available
    values = { names = ["us-east-1a"] }
  }

  override_data {
    target = data.aws_ami.ubuntu
    values = { id = "ami-0123456789abcdef0" }
  }

  override_data {
    target = data.aws_partition.current
    values = { partition = "aws" }
  }

  override_data {
    target = data.aws_iam_policy_document.assume_instance_role
    values = { json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}" }
  }

  override_data {
    target = data.aws_iam_policy_document.read_psk
    values = { json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}" }
  }
}

variables {
  aws_region      = "us-east-1"
  gateway_address = "vpn.example.com"
  gateway_id      = "@vpn.example.com"
  remote_cidr     = "192.168.10.0/24"
  psk_secret_arn  = "arn:aws:secretsmanager:us-east-1:123456789012:secret:example-AbCdEf"
}

run "default_fleet" {
  command = plan

  assert {
    condition     = length(aws_instance.clients) == 250
    error_message = "The default fleet must have 250 clients."
  }

  assert {
    condition     = aws_instance.clients[0].tags.Name == "vpn-client-001" && aws_instance.clients[249].tags.Name == "vpn-client-250"
    error_message = "Client identities must be distinct and numbered from 001 through 250."
  }

  assert {
    condition     = strcontains(aws_instance.clients[0].user_data, "leftid=@vpn-client-001") && strcontains(aws_instance.clients[0].user_data, "rightsubnet=192.168.10.0/24")
    error_message = "Client bootstrap must contain the client identity and remote network."
  }

  assert {
    condition     = aws_instance.clients[0].metadata_options[0].http_tokens == "required" && aws_instance.clients[0].root_block_device[0].encrypted
    error_message = "Clients must require IMDSv2 and encrypt the root volume."
  }
}

run "single_client" {
  command = plan

  variables {
    client_count = 1
  }

  assert {
    condition     = length(aws_instance.clients) == 1
    error_message = "The fleet size must be configurable."
  }
}

run "reject_oversized_fleet" {
  command = plan

  variables {
    client_count = 251
  }

  expect_failures = [var.client_count]
}

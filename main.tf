data "aws_availability_zones" "available" {
  state = "available"
}

data "aws_partition" "current" {}

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

resource "aws_vpc" "clients" {
  cidr_block           = "10.240.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = { Name = "ipsec-clients" }
}

resource "aws_subnet" "clients" {
  vpc_id                  = aws_vpc.clients.id
  cidr_block              = "10.240.0.0/23"
  availability_zone       = data.aws_availability_zones.available.names[0]
  map_public_ip_on_launch = true

  tags = { Name = "ipsec-clients" }
}

resource "aws_internet_gateway" "clients" {
  vpc_id = aws_vpc.clients.id

  tags = { Name = "ipsec-clients" }
}

resource "aws_route_table" "clients" {
  vpc_id = aws_vpc.clients.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.clients.id
  }

  tags = { Name = "ipsec-clients" }
}

resource "aws_route_table_association" "clients" {
  subnet_id      = aws_subnet.clients.id
  route_table_id = aws_route_table.clients.id
}

resource "aws_security_group" "clients" {
  name_prefix = "ipsec-clients-"
  description = "Outbound access for client-initiated IPsec and bootstrapping"
  vpc_id      = aws_vpc.clients.id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

data "aws_iam_policy_document" "assume_instance_role" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "clients" {
  name_prefix        = "ipsec-clients-"
  assume_role_policy = data.aws_iam_policy_document.assume_instance_role.json
}

data "aws_iam_policy_document" "read_psk" {
  statement {
    actions   = ["secretsmanager:GetSecretValue"]
    resources = [var.psk_secret_arn]
  }
}

resource "aws_iam_role_policy" "read_psk" {
  role   = aws_iam_role.clients.id
  policy = data.aws_iam_policy_document.read_psk.json
}

resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.clients.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "clients" {
  name_prefix = "ipsec-clients-"
  role        = aws_iam_role.clients.name
}

resource "aws_instance" "clients" {
  count = var.client_count

  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.clients.id
  vpc_security_group_ids      = [aws_security_group.clients.id]
  iam_instance_profile        = aws_iam_instance_profile.clients.name
  associate_public_ip_address = true

  metadata_options {
    http_tokens = "required"
  }

  root_block_device {
    encrypted = true
  }

  user_data = "#cloud-config\n${yamlencode({
    write_files = [{
      path        = "/usr/local/sbin/configure-ipsec-client"
      permissions = "0700"
      content = templatefile("${path.module}/configure-ipsec-client.sh.tftpl", {
        region          = var.aws_region
        secret_arn      = var.psk_secret_arn
        gateway_address = var.gateway_address
        gateway_id      = var.gateway_id
        remote_cidr     = var.remote_cidr
        client_id       = format("%s-%03d", var.client_id_prefix, count.index + 1)
      })
    }]
    runcmd = [["/usr/local/sbin/configure-ipsec-client"]]
  })}"

  user_data_replace_on_change = true

  tags = { Name = format("%s-%03d", var.client_id_prefix, count.index + 1) }

  depends_on = [aws_iam_role_policy.read_psk, aws_iam_role_policy_attachment.ssm, aws_route_table_association.clients]
}

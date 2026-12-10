output "instance_ids" {
  description = "EC2 instance IDs keyed by client identity."
  value       = { for instance in aws_instance.clients : instance.tags.Name => instance.id }
}

output "public_ips" {
  description = "Public IP addresses keyed by client identity."
  value       = { for instance in aws_instance.clients : instance.tags.Name => instance.public_ip }
}

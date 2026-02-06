output "server_public_ip" {
  value = aws_instance.server.public_ip
}

output "server_region" {
  value = var.server_region
}

output "client_public_ip" {
  value = aws_instance.client.public_ip
}

output "client_region" {
  value = var.client_region
}

output "ssh_server" {
  value = "ssh -i ~/.ssh/dev-aws ubuntu@${aws_instance.server.public_ip}"
}

output "ssh_client" {
  value = "ssh -i ~/.ssh/dev-aws ubuntu@${aws_instance.client.public_ip}"
}

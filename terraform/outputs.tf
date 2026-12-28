output "instance_id" {
  value       = aws_instance.app.id
  description = "EC2 instance ID for SSM deployment."
}

output "public_ip" {
  value       = aws_instance.app.public_ip
  description = "Public IPv4 address of the application server."
}

output "application_url" {
  value       = "http://${aws_instance.app.public_ip}"
  description = "Public application URL."
}

output "ecr_repository_url" {
  value       = aws_ecr_repository.app.repository_url
  description = "ECR repository URL."
}

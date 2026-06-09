# ------------------------------------------------------------------------------
# Monitoring Module — Outputs
# ------------------------------------------------------------------------------

output "ec2_role_arn" {
  description = "ARN of the EC2 IAM role"
  value       = aws_iam_role.ec2_role.arn
}

output "ec2_instance_profile_arn" {
  description = "ARN of the EC2 instance profile"
  value       = aws_iam_instance_profile.ec2_profile.arn
}

output "ec2_instance_profile_name" {
  description = "Name of the EC2 instance profile"
  value       = aws_iam_instance_profile.ec2_profile.name
}

output "backend_log_group_name" {
  description = "Name of the backend application log group"
  value       = aws_cloudwatch_log_group.backend_application.name
}

output "backend_log_group_arn" {
  description = "ARN of the backend application log group"
  value       = aws_cloudwatch_log_group.backend_application.arn
}

output "access_log_group_name" {
  description = "Name of the access log group"
  value       = aws_cloudwatch_log_group.backend_access.name
}

output "infrastructure_log_group_name" {
  description = "Name of the infrastructure log group"
  value       = aws_cloudwatch_log_group.infrastructure.name
}

# ------------------------------------------------------------------------------
# Monitoring Module — Variables
# ------------------------------------------------------------------------------

variable "project_name" {
  description = "Project name used for resource naming"
  type        = string
}

variable "ecr_repository_arn" {
  description = "ARN of the ECR repository for pull policy"
  type        = string
}

variable "asg_name" {
  description = "Name of the Auto Scaling Group (for CPU alarm)"
  type        = string
}

variable "alb_arn_suffix" {
  description = "ARN suffix of the ALB (for CloudWatch dimensions)"
  type        = string
}

variable "target_group_arn_suffix" {
  description = "ARN suffix of the target group (for CloudWatch dimensions)"
  type        = string
}

variable "redis_cluster_id" {
  description = "ElastiCache Redis cluster ID (for CloudWatch dimensions)"
  type        = string
  default     = ""
}

variable "alarm_sns_topic_arn" {
  description = "SNS topic ARN for alarm notifications (optional)"
  type        = string
  default     = ""
}

variable "common_tags" {
  description = "Common tags to apply to all resources"
  type        = map(string)
  default     = {}
}

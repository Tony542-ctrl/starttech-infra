# ------------------------------------------------------------------------------
# StartTech Infrastructure — Root Module Composition
# Wires together all infrastructure modules.
# ------------------------------------------------------------------------------

data "aws_caller_identity" "current" {}

# --- Networking ---
module "networking" {
  source = "./modules/networking"

  project_name      = var.project_name
  vpc_cidr          = var.vpc_cidr
  app_port          = var.app_port
  ssh_allowed_cidrs = var.ssh_allowed_cidrs

  common_tags = local.common_tags
}

# --- Monitoring (creates IAM roles needed by compute) ---
module "monitoring" {
  source = "./modules/monitoring"

  project_name           = var.project_name
  ecr_repository_arn     = module.compute.ecr_repository_arn
  asg_name               = module.compute.asg_name
  alb_arn_suffix         = module.compute.alb_arn_suffix
  target_group_arn_suffix = module.compute.target_group_arn_suffix
  redis_cluster_id       = "${var.project_name}-redis"
  alarm_sns_topic_arn    = var.alarm_sns_topic_arn

  common_tags = local.common_tags
}

# --- Storage (S3, CloudFront, ElastiCache) ---
module "storage" {
  source = "./modules/storage"

  project_name            = var.project_name
  aws_account_id          = data.aws_caller_identity.current.account_id
  private_subnet_ids      = module.networking.private_subnet_ids
  redis_security_group_id = module.networking.redis_security_group_id
  redis_node_type         = var.redis_node_type

  common_tags = local.common_tags
}

# --- Compute (ALB, ASG, ECR) ---
module "compute" {
  source = "./modules/compute"

  project_name              = var.project_name
  aws_region                = var.aws_region
  environment               = var.environment
  vpc_id                    = module.networking.vpc_id
  public_subnet_ids         = module.networking.public_subnet_ids
  private_subnet_ids        = module.networking.private_subnet_ids
  alb_security_group_id     = module.networking.alb_security_group_id
  backend_security_group_id = module.networking.backend_security_group_id
  instance_profile_arn      = module.monitoring.ec2_instance_profile_arn
  instance_type             = var.instance_type
  app_port                  = var.app_port
  image_tag                 = var.image_tag
  redis_endpoint            = module.storage.redis_connection_string
  mongodb_uri               = var.mongodb_uri
  log_group_name            = module.monitoring.backend_log_group_name
  asg_min                   = var.asg_min
  asg_max                   = var.asg_max
  asg_desired               = var.asg_desired

  common_tags = local.common_tags
}

# --- Local Values ---
locals {
  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}

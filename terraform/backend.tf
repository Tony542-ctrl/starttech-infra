# ------------------------------------------------------------------------------
# StartTech Infrastructure — Remote State Backend
# Uncomment and configure after creating the S3 bucket and DynamoDB table
# for state management.
# ------------------------------------------------------------------------------

# terraform {
#   backend "s3" {
#     bucket         = "starttech-terraform-state"
#     key            = "infrastructure/terraform.tfstate"
#     region         = "us-east-1"
#     encrypt        = true
#     dynamodb_table = "starttech-terraform-locks"
#   }
# }

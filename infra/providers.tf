# Provider for management account operations
provider "aws" {
  alias  = "management"
  region = "ap-southeast-2"
}

# Provider for the new member account (only use after account is created)
provider "aws" {
  alias  = "dev"
  region = var.aws_region
  # Use an explicitly provided member_account_id
  assume_role {
    role_arn = var.member_account_id == "" ? "arn:aws:iam::000000000000:role/OrganizationAccountAccessRole" : "arn:aws:iam::${var.member_account_id}:role/OrganizationAccountAccessRole"
  }
  skip_credentials_validation = var.member_account_id == ""
  skip_requesting_account_id  = var.member_account_id == ""
  skip_metadata_api_check     = var.member_account_id == ""
}
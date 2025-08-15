variable "account_slug" {
  description = "Human-friendly slug / short identifier used in naming & emails"
  type        = string
  default     = "dev-quackpipe-1"
}

# Account (display) name for the member account
variable "account_name" {
  description = "Logical display name for the dev AWS account"
  type        = string
  default     = "dev-quackpipe"
}

# (Optional) If you later need the numeric 12-digit member account ID as an input (often it's an output instead)
variable "member_account_id" {
  description = "12-digit AWS member account ID (leave blank when creating the account)"
  type        = string
  default     = ""
  validation {
    condition     = var.member_account_id == "" || can(regex("^\\d{12}$", var.member_account_id))
    error_message = "member_account_id must be exactly 12 digits or empty."
  }
}

variable "glue_role" {
  description = "IAM role name for AWS Glue"
  type        = string
  default     = "role-dev-quackpipe-glue"
}

variable "s3_bucket_name" {
  description = "S3 bucket name for Glue scripts and data"
  type        = string
  default     = "bckt-dev-quackpipe"
}

variable "aws_region" {
  description = "AWS region for resources"
  type        = string
  default     = "us-east-1"
  validation {
    condition     = contains(["us-east-1", "us-west-2", "eu-west-1"], var.aws_region)
    error_message = "Region must be one of the approved regions."
  }
}

variable "my_public_ip" {
  description = "Your public IP (no /32). Put real value in terraform.tfvars (not committed)."
  type        = string
  default     = ""
  validation {
    condition     = var.my_public_ip == "" || can(regex("^([0-9]{1,3}\\.){3}[0-9]{1,3}$", var.my_public_ip))
    error_message = "my_public_ip must be an IPv4 address."
  }
}

variable "ssh_public_key" {
  description = "SSH public key (leave blank here; set in terraform.tfvars)."
  type        = string
  default     = ""
}

# Base domain used for constructing account email addresses. Empty by default so that
# real domain is supplied via terraform.tfvars
variable "account_email_domain" {
  description = "Base domain for AWS account email addresses (e.g. example.com). Provide in tfvars; leave blank for no email generation."
  type        = string
  default     = ""
  validation {
    condition     = var.account_email_domain == "" || can(regex("^[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$", var.account_email_domain))
    error_message = "account_email_domain must be a valid domain name (e.g. example.com) or empty."
  }
}

# Local relative path to the Glue job script (repo root relative). Used for S3 upload.
variable "glue_job_script_path" {
  description = "Relative filesystem path (from repo root) to nfl_team_season_total.py script"
  type        = string
  default     = "../nfl_team_season_total.py"
}

# Local relative path to the built wheel to ship as extra py file.
variable "glue_job_wheel_path" {
  description = "Relative filesystem path (from infra/ directory) to quackpipe wheel file"
  type        = string
  default     = "../dist/quackpipe-0.1.0-py3-none-any.whl"
}

# S3 key prefix for Glue artifacts (scripts, wheels)
variable "glue_artifacts_prefix" {
  description = "Prefix within the bucket for Glue artifacts (no leading slash)"
  type        = string
  default     = "scripts"
}
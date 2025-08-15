# S3 bucket for Glue scripts and data
resource "aws_s3_bucket" "quackpipe_bucket" {
  provider = aws.dev
  bucket   = "${var.s3_bucket_name}-${var.aws_region}" # Include region for uniqueness

  tags = {
    Environment = "dev"
    Project     = "quackpipe"
    Purpose     = "glue-scripts-data"
    Region      = var.aws_region
  }

  depends_on = [aws_organizations_account.dev_quackpipe_account]
}

# Create scripts folder structure
resource "aws_s3_object" "scripts_folder" {
  provider = aws.dev
  bucket   = aws_s3_bucket.quackpipe_bucket.id
  key      = "scripts/"

  tags = {
    Environment = "dev"
    Project     = "quackpipe"
  }
}

# Create data folder structure
resource "aws_s3_object" "data_folder" {
  provider = aws.dev
  bucket   = aws_s3_bucket.quackpipe_bucket.id
  key      = "data/"

  tags = {
    Environment = "dev"
    Project     = "quackpipe"
  }
}

# Create tmp folder structure
resource "aws_s3_object" "tmp_folder" {
  provider = aws.dev
  bucket   = aws_s3_bucket.quackpipe_bucket.id
  key      = "tmp/"

  tags = {
    Environment = "dev"
    Project     = "quackpipe"
  }
}

# Create results folder structure
resource "aws_s3_object" "results_folder" {
  provider = aws.dev
  bucket   = aws_s3_bucket.quackpipe_bucket.id
  key      = "results/"

  tags = {
    Environment = "dev"
    Project     = "quackpipe"
  }
}

resource "random_string" "suffix" {
  length  = 8
  special = false
  upper   = false
}

# S3 bucket for CloudTrail (create first)
resource "aws_s3_bucket" "cloudtrail_bucket" {
  provider = aws.dev
  bucket   = "cloudtrail-debug-${random_string.suffix.result}"
}

# Create nested data/nfl/ folder structure (explicit for clarity even though object uploads will create it implicitly)
resource "aws_s3_object" "data_nfl_folder" {
  provider = aws.dev
  bucket   = aws_s3_bucket.quackpipe_bucket.id
  key      = "data/nfl/"

  tags = {
    Environment = "dev"
    Project     = "quackpipe"
  }
}

# Discover and upload all CSV files from the local data/nfl directory
locals {
  nfl_data_files = fileset("${path.module}/../data/nfl", "*.csv")
}

resource "aws_s3_object" "nfl_data_files" {
  for_each = { for filename in local.nfl_data_files : filename => filename }
  provider = aws.dev
  bucket   = aws_s3_bucket.quackpipe_bucket.id
  key      = "data/nfl/${each.value}"
  source   = "${path.module}/../data/nfl/${each.value}"
  etag     = filemd5("${path.module}/../data/nfl/${each.value}")
  content_type = "text/csv"

  tags = {
    Environment = "dev"
    Project     = "quackpipe"
    Dataset     = "nfl"
  }

  depends_on = [aws_s3_object.data_nfl_folder]
}